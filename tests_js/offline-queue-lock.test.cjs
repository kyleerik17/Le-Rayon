const assert = require('node:assert/strict');
const test = require('node:test');
const createQueueLock = require('../inventory/static/inventory/queue-lock.js');

test('serializes queue updates for the same user without Web Locks support', async () => {
  const lock = createQueueLock();
  const steps = [];
  let releaseFirst;
  const firstGate = new Promise((resolve) => { releaseFirst = resolve; });

  const first = lock.run('user-1', async () => {
    steps.push('first-start');
    await firstGate;
    steps.push('first-end');
  });
  const second = lock.run('user-1', async () => { steps.push('second'); });
  const otherUser = lock.run('user-2', async () => { steps.push('other-user'); });

  await new Promise(setImmediate);
  assert.deepEqual(steps, ['first-start', 'other-user']);
  releaseFirst();
  await Promise.all([first, second, otherUser]);
  assert.deepEqual(steps, ['first-start', 'other-user', 'first-end', 'second']);
});

test('uses the browser Web Locks API when available', async () => {
  const calls = [];
  const lock = createQueueLock({
    request(name, operation) {
      calls.push(name);
      return operation();
    },
  });

  assert.equal(await lock.run('stockpro-user-7', async () => 'done'), 'done');
  assert.deepEqual(calls, ['stockpro-user-7']);
});
