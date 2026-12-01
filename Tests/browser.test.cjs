const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const root = path.join(__dirname, '..', 'Browser', 'Shared');
(async () => {
  const events = {}, sent = [];
  let storageChanged, clock = 0;
  class Element {
    constructor(link = null, input = false) { this.link = link; this.input = input; }
    closest(selector) { return selector.startsWith('a,') ? this.link : (this.input ? this : null); }
  }
  const context = {
    Element, performance: { now: () => clock },
    document: { addEventListener: (name, fn) => { events[name] = fn; } },
    chrome: { storage: { local: { get: (defaults, callback) => callback({ ...defaults, hoverPattern: 'pulse' }) },
      onChanged: { addListener: fn => { storageChanged = fn; } } },
      runtime: { sendMessage: message => sent.push(message) } }
  };
  vm.runInNewContext(fs.readFileSync(path.join(root, 'content.js'), 'utf8'), context);
  const link = {}, target = new Element(link), child = new Element(link);
  events.mouseover({ target });
  assert.equal(sent[0].pattern, 'single', 'obsolete pattern normalizes');
  clock += 200; events.mouseover({ target: child });
  assert.equal(sent.length, 1, 'hovering descendants does not fire duplicate effects');
  storageChanged({ clickPattern: { newValue: 'triple' } });
  events.click({ target });
  assert.equal(sent[1].pattern, 'triple', 'selected click pattern is preserved');
  clock += 200; events.click({ target: new Element(null, true) });
  assert.equal(sent.length, 2, 'form controls do not trigger');
  storageChanged({ enableExtension: { newValue: false } });
  clock += 200; events.click({ target });
  assert.equal(sent.length, 2, 'disabled extension stays silent');
  let handler, payload, response, fail = false, calls = 0;
  vm.runInNewContext(fs.readFileSync(path.join(root, 'background.js'), 'utf8'), {
    chrome: { runtime: { onMessage: { addListener: fn => { handler = fn; } } } },
    fetch: async (url, options) => {
      calls++; payload = JSON.parse(options.body);
      if (fail) throw new Error('offline');
      return { ok: true };
    }
  });
  assert.equal(handler({ type: 'TRIGGER_HAPTIC', pattern: 'pulse' }, {}, () => {}), false);
  assert.equal(calls, 0, 'unsupported effects never reach HID bridge');
  handler({ type: 'TRIGGER_HAPTIC', pattern: 'double' }, {}, value => { response = value; });
  await new Promise(resolve => setImmediate(resolve));
  assert.deepEqual(payload, { pattern: 'double' }, 'only the selected pattern is forwarded');
  assert.equal(response.accepted, true);
  fail = true;
  handler({ type: 'TRIGGER_HAPTIC', pattern: 'single' }, {}, value => { response = value; });
  await new Promise(resolve => setImmediate(resolve));
  assert.equal(response.accepted, false, 'bridge failure is not reported as sent');
  console.log('Passed browser interaction and bridge-forwarding checks');
})();
