const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

function makeWindow(testBuild) {
  class FakeRequest {
    constructor(url) {
      this.url = url;
    }
  }
  class FakeXMLHttpRequest {
    open(method, url) {
      this.opened = `${method} ${url}`;
    }
  }
  const window = {
    __ROSHAN_AUTH_EMULATOR_REQUIRED__: testBuild,
    fetch: async () => 'sent',
    location: { href: 'http://127.0.0.1:5510/' },
  };
  const context = {
    window,
    Request: FakeRequest,
    XMLHttpRequest: FakeXMLHttpRequest,
    URL,
  };
  vm.runInNewContext(
    fs.readFileSync('web/firebase_auth_network_guard.js', 'utf8'),
    context,
  );
  return { window, FakeRequest, FakeXMLHttpRequest };
}

async function run() {
  const isolated = makeWindow(true);
  await assert.rejects(
    isolated.window.fetch('https://identitytoolkit.googleapis.com/v1/accounts:signUp'),
    /Live Firebase Auth endpoint blocked/,
  );
  assert.equal(isolated.window.__ROSHAN_AUTH_NETWORK_GUARD_VIOLATION__, true);
  await assert.rejects(
    isolated.window.fetch(new isolated.FakeRequest('https://securetoken.googleapis.com/v1/token')),
    /Live Firebase Auth endpoint blocked/,
  );
  assert.throws(
    () => new isolated.FakeXMLHttpRequest().open('POST', 'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword'),
    /Live Firebase Auth endpoint blocked/,
  );
  assert.equal(
    await isolated.window.fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp'),
    'sent',
  );

  const normal = makeWindow(false);
  assert.equal(
    await normal.window.fetch('https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword'),
    'sent',
  );
  console.log('Firebase auth network guard tests passed.');
}

run().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
