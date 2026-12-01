const supported = new Set(['single', 'double', 'triple', 'heartbeat']);
chrome.runtime.onMessage.addListener((message, sender, sendResponse) => {
  if (message.type !== 'TRIGGER_HAPTIC' || !supported.has(message.pattern)) return false;
  fetch('http://127.0.0.1:3000/haptic', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ pattern: message.pattern })
  }).then(response => sendResponse({ accepted: response.ok }))
    .catch(() => sendResponse({ accepted: false }));
  return true;
});
