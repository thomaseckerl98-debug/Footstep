// Kleine Infofenster blenden sich nach 10 Sekunden von selbst aus (am Handy gibt es kein „Maus wegbewegen“). Jede Änderung von Inhalt oder Ort zählt neu.
export function selbstAus(el, ms = 10000) {
  if (!el || el._selbstAus) return; el._selbstAus = true; let uhr = 0, weg = 0, stand = '';
  const neu = () => {
    if (el.hidden) { clearTimeout(uhr); clearTimeout(weg); stand = ''; return; }
    const jetzt = el.innerHTML + el.style.left + el.style.top; if (jetzt === stand) return; stand = jetzt;
    clearTimeout(uhr); clearTimeout(weg); el.classList.remove('blendet-aus');
    uhr = setTimeout(() => { el.classList.add('blendet-aus'); weg = setTimeout(() => { el.hidden = true; el.classList.remove('blendet-aus'); }, 700); }, ms);
  };
  new MutationObserver(neu).observe(el, { attributes: true, attributeFilter: ['hidden', 'style'], childList: true, subtree: true, characterData: true }); neu();
}
