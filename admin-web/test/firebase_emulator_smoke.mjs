import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { initializeApp } from 'firebase/app';
import {
  applyActionCode,
  confirmPasswordReset,
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  inMemoryPersistence,
  initializeAuth,
  sendEmailVerification,
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
} from 'firebase/auth';

const projectId = process.env.FIREBASE_PROJECT_ID || 'demo-roshankhet';
const emulatorHost = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
assert.equal(projectId, 'demo-roshankhet', 'Smoke test must use the isolated demo project.');
assert.equal(emulatorHost, '127.0.0.1:9099', 'Smoke test must use the local Auth Emulator.');

const app = initializeApp({
  apiKey: 'emulator-api-key',
  authDomain: `${projectId}.firebaseapp.com`,
  projectId,
  appId: '1:123456789:web:emulator-test',
});
const auth = initializeAuth(app, { persistence: inMemoryPersistence });
connectAuthEmulator(auth, `http://${emulatorHost}`, { disableWarnings: true });

const email = `admin-web-sdk-${randomUUID()}@example.test`;
const originalPassword = 'Emulator-Only-Password-123!';
const updatedPassword = 'Emulator-Reset-Password-456!';

async function latestActionCode(requestType) {
  const response = await fetch(
    `http://${emulatorHost}/emulator/v1/projects/${projectId}/oobCodes`,
  );
  assert.equal(response.ok, true, 'Could not read emulator-generated action codes.');
  const { oobCodes = [] } = await response.json();
  const match = oobCodes.filter(
    (entry) => entry.email?.toLowerCase() === email.toLowerCase()
      && entry.requestType === requestType,
  ).at(-1);
  assert.ok(match?.oobCode, `Missing emulator action code: ${requestType}`);
  return match.oobCode;
}

try {
  const created = await createUserWithEmailAndPassword(auth, email, originalPassword);
  assert.ok(created.user.uid);
  const idToken = await created.user.getIdToken();
  assert.ok(idToken);
  console.log('PASS Web Firebase SDK emulator signup and ID token retrieval');

  await assert.rejects(
    createUserWithEmailAndPassword(auth, email, originalPassword),
    (error) => error.code === 'auth/email-already-in-use',
  );
  console.log('PASS duplicate registration rejected');

  await sendEmailVerification(auth.currentUser);
  await applyActionCode(auth, await latestActionCode('VERIFY_EMAIL'));
  await auth.currentUser.reload();
  assert.equal(auth.currentUser.emailVerified, true);
  console.log('PASS Web Firebase SDK email verification action');

  const apiBaseUrl = process.env.ROSHAN_API_BASE_URL;
  assert.ok(apiBaseUrl?.startsWith('http://127.0.0.1:'), 'Smoke test requires a local Django API.');
  const bearerToken = await auth.currentUser.getIdToken(true);
  const onboardingResponse = await fetch(`${apiBaseUrl}accounts/onboard/`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${bearerToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ full_name: 'Web SDK Buyer', role: 'BUYER' }),
  });
  const profile = await onboardingResponse.json();
  assert.equal(onboardingResponse.status, 201, 'Web SDK token was not accepted for onboarding.');
  assert.equal(profile.role, 'BUYER');
  const meResponse = await fetch(`${apiBaseUrl}accounts/me/`, {
    headers: { Authorization: `Bearer ${bearerToken}` },
  });
  assert.equal(meResponse.status, 200, 'Web SDK bearer token was not accepted by Django.');
  assert.equal((await meResponse.json()).email, email);
  console.log('PASS Web Firebase SDK → Django HTTP onboarding, bearer auth, and profile mapping');

  await sendPasswordResetEmail(auth, email);
  await confirmPasswordReset(auth, await latestActionCode('PASSWORD_RESET'), updatedPassword);
  console.log('PASS Web Firebase SDK password reset action');

  await auth.signOut();
  await assert.rejects(
    signInWithEmailAndPassword(auth, email, originalPassword),
    (error) => ['auth/invalid-credential', 'auth/wrong-password'].includes(error.code),
  );
  const signedIn = await signInWithEmailAndPassword(auth, email, updatedPassword);
  assert.ok(await signedIn.user.getIdToken(true));
  console.log('PASS Web Firebase SDK login, invalid password, and forced token refresh');

  await auth.signOut();
  assert.equal(auth.currentUser, null);
  console.log('PASS Web Firebase SDK logout');
} finally {
  await auth.signOut();
}
