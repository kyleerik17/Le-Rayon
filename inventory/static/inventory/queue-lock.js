((root, createQueueLock) => {
  const queueLock = createQueueLock(root.navigator?.locks);
  if (typeof module === 'object' && module.exports) module.exports = createQueueLock;
  else root.StockProQueueLock = queueLock;
})(typeof window === 'undefined' ? globalThis : window, (lockManager) => {
  const pendingByName = new Map();

  return {
    run(name, operation) {
      if (lockManager?.request) return lockManager.request(name, operation);

      const previous = pendingByName.get(name) || Promise.resolve();
      const result = previous.then(operation, operation);
      pendingByName.set(name, result.then(() => undefined, () => undefined));
      return result;
    },
  };
});
