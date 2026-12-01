const supported = new Set(['none', 'single', 'double', 'triple', 'heartbeat']);
let settings = { enableExtension: true, hoverPattern: 'single', clickPattern: 'single' };
let lastTriggerTime = -Infinity;
let lastHoverTarget = null;
function normalize(items) {
  return { ...items,
    hoverPattern: supported.has(items.hoverPattern) ? items.hoverPattern : 'single',
    clickPattern: supported.has(items.clickPattern) ? items.clickPattern : 'single' };
}
chrome.storage.local.get(settings, items => { settings = normalize(items); });
chrome.storage.onChanged.addListener(changes => {
  for (const key of Object.keys(settings)) if (changes[key]) settings[key] = changes[key].newValue;
  settings = normalize(settings);
});
function trigger(pattern) {
  if (!settings.enableExtension || pattern === 'none') return;
  const now = performance.now();
  if (now - lastTriggerTime < 150) return;
  lastTriggerTime = now;
  chrome.runtime.sendMessage({ type: 'TRIGGER_HAPTIC', pattern });
}
document.addEventListener('mouseover', event => {
  if (!(event.target instanceof Element)) return;
  const target = event.target.closest('a,button,[role="button"]');
  if (target && target !== lastHoverTarget) trigger(settings.hoverPattern);
  lastHoverTarget = target;
});
document.addEventListener('click', event => {
  if (!(event.target instanceof Element) || event.target.closest('input,textarea,select')) return;
  trigger(settings.clickPattern);
});
