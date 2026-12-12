import { useEffect } from 'react';

// On a phone, every table with a header row becomes a stack of cards, one per row, each value labelled with its
// column heading (styles in index.css). This writes the labels, for tables that exist now and ones loaded later.
// A table that must stay a table (a comparison grid) opts out with data-keep-table.
function label() {
  document.querySelectorAll('table:not([data-keep-table])').forEach(table => {
    const heads = [...table.querySelectorAll('thead tr:last-child th')].map(th => th.textContent.trim());
    if (!heads.length) return;
    table.classList.add('stacks');
    table.querySelectorAll('tbody tr').forEach(row => {
      [...row.children].forEach((cell, i) => {
        const text = cell.colSpan > 1 ? '' : heads[i] || '';
        if (cell.dataset.label !== text) cell.dataset.label = text;
      });
    });
  });
}

export default function ResponsiveTables() {
  useEffect(() => {
    let frame = 0;
    const schedule = () => { if (!frame) frame = requestAnimationFrame(() => { frame = 0; label(); }); };
    schedule();
    const observer = new MutationObserver(schedule);
    observer.observe(document.body, { childList: true, subtree: true });
    return () => { observer.disconnect(); cancelAnimationFrame(frame); };
  }, []);
  return null;
}
