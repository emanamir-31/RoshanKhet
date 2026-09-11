import { initializeApp } from 'firebase/app';
import {
  getAuth,
  GoogleAuthProvider,
  signInWithPopup,
  signInWithEmailAndPassword,
  createUserWithEmailAndPassword,
  signOut,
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

const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'AIzaSyDLKGxOw8twYd0OcwtqpF0DrSjFSTYlj7Y',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'roshan-khet.firebaseapp.com',
  databaseURL: import.meta.env.VITE_FIREBASE_DATABASE_URL || 'https://roshan-khet-default-rtdb.firebaseio.com',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'roshan-khet',
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'roshan-khet.firebasestorage.app',
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '312187950549',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:312187950549:web:09278ea0cf604f6bed995c',
};

const app = initializeApp(firebaseConfig);
export const auth = getAuth(app);
export const googleProvider = new GoogleAuthProvider();
export const database = getDatabase(app);

export {
  signInWithPopup,
  signInWithEmailAndPassword,
  createUserWithEmailAndPassword,
  signOut,
  ref,
  onValue,
  set,
  update,
  remove,
  push,
};
export default app;
