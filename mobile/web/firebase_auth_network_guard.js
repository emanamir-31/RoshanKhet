(() => {
  const isTestBuild = () =>
    window.__ROSHAN_AUTH_EMULATOR_REQUIRED__ === true;
  const isLiveAuthEndpoint = (url) => {
    try {
      const parsed = new URL(url, window.location.href);
      return (
        parsed.hostname === 'identitytoolkit.googleapis.com' ||
        parsed.hostname === 'securetoken.googleapis.com'
      );
    } catch (_) {
      return false;
    }
  };
  const blockIfLive = (url) => {
    if (isTestBuild() && isLiveAuthEndpoint(url)) {
      window.__ROSHAN_AUTH_NETWORK_GUARD_VIOLATION__ = true;
      throw new Error('Live Firebase Auth endpoint blocked in emulator test mode.');
    }
  };

  const originalFetch = window.fetch.bind(window);
  window.fetch = (input, ...args) => {
    try {
      blockIfLive(input instanceof Request ? input.url : input);
    } catch (error) {
      return Promise.reject(error);
    }
    return originalFetch(input, ...args);
  };

  const originalOpen = XMLHttpRequest.prototype.open;
  XMLHttpRequest.prototype.open = function (method, url, ...args) {
    blockIfLive(url);
    return originalOpen.call(this, method, url, ...args);
  };
})();
