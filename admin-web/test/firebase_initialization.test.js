// @vitest-environment node
import { afterEach, expect, test } from 'vitest';
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getDatabase, goOffline } from 'firebase/database';

let app;
afterEach(async () => {
  if (app) await deleteApp(app);
  app = undefined;
});

test('real Firebase modules register auth and database on the same app', () => {
  // No sign-in, database operations, or live project credentials are used.
  app = initializeApp({
    apiKey: 'startup-test-only',
    projectId: 'roshan-khet-startup-test',
    databaseURL: 'https://roshan-khet-startup-test-default-rtdb.firebaseio.com',
  }, 'admin-startup-test');
  expect(getAuth(app).app).toBe(app);
  const database = getDatabase(app);
  goOffline(database);
  expect(database.app).toBe(app);
});
