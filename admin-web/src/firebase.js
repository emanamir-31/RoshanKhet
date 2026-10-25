import { initializeApp } from 'firebase/app';
import {
  getAuth,
  onAuthStateChanged,
  GoogleAuthProvider,
  signInWithPopup,
  signInWithEmailAndPassword,
  createUserWithEmailAndPassword,
  signOut,
  connectAuthEmulator,
} from 'firebase/auth';
import {
  getDatabase,
  ref,
  onValue,
  set,
  update,
  remove,
  push,
} from 'firebase/database';

const emulatorHost = import.meta.env.VITE_FIREBASE_AUTH_EMULATOR_HOST;
const configuredProjectId = import.meta.env.VITE_FIREBASE_PROJECT_ID || 'roshan-khet';
const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'AIzaSyDLKGxOw8twYd0OcwtqpF0DrSjFSTYlj7Y',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'roshan-khet.firebaseapp.com',
  databaseURL: emulatorHost
    ? `http://${emulatorHost}:9000/?ns=${configuredProjectId}-default-rtdb`
    : (import.meta.env.VITE_FIREBASE_DATABASE_URL || 'https://roshan-khet-default-rtdb.firebaseio.com'),
  projectId: configuredProjectId,
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'roshan-khet.firebasestorage.app',
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '312187950549',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:312187950549:web:09278ea0cf604f6bed995c',
};

const app = initializeApp(firebaseConfig);
export const auth = getAuth(app);
const authEmulatorHost = emulatorHost;
const authEmulatorPort = import.meta.env.VITE_FIREBASE_AUTH_EMULATOR_PORT || '9099';
if (authEmulatorHost) {
  if (import.meta.env.PROD || !firebaseConfig.projectId.startsWith('demo-')) {
    throw new Error('Firebase Auth Emulator requires a non-production build and demo-* project ID.');
  }
  connectAuthEmulator(auth, `http://${authEmulatorHost}:${authEmulatorPort}`, {
    disableWarnings: true,
  });
}
export const googleProvider = new GoogleAuthProvider();
export const database = getDatabase(app);

export {
  signInWithPopup,
  signInWithEmailAndPassword,
  createUserWithEmailAndPassword,
  signOut,
  onAuthStateChanged,
  ref,
  onValue,
  set,
  update,
  remove,
  push,
};
export default app;
