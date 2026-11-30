export const JOB_PATHS = {
  artificer: 'M12 3l7 3v5c0 5-3 8.5-7 10-4-1.5-7-5-7-10V6l7-3zM12 7v10M8.5 11h7',
  bloodknight: 'M12 3l7 3v5c0 5-3 8.5-7 10-4-1.5-7-5-7-10V6l7-3zM12 8c-2 3-2.6 4.2-2.6 5.2a2.6 2.6 0 005.2 0c0-1-.6-2.2-2.6-5.2z',
  spearman: 'M4 20L15 9M15 9l1-5 4 4-5 1zM6.5 15l2.5 2.5M3 21l2-2',
  analyst: 'M19 5l-8.5 8.5M19 5l-1 4-4 1M8 11.5l4.5 4.5M5 19l3-3M4 20l1-1',
  scout: 'M7 3c7 3 7 15 0 18M7 3v18M4 12h15M16 9l3 3-3 3',
  tamer: 'M12 20c-3 0-5-1.8-5-4s2.2-4 5-4 5 1.8 5 4-2 4-5 4zM6 10.5a1.6 1.6 0 100-3.2 1.6 1.6 0 000 3.2zM10 7.2a1.6 1.6 0 100-3.2 1.6 1.6 0 000 3.2zM14 7.2a1.6 1.6 0 100-3.2 1.6 1.6 0 000 3.2zM18 10.5a1.6 1.6 0 100-3.2 1.6 1.6 0 000 3.2z',
  exorcist: 'M8 3h8v18H8zM10 6.5h4M12 6.5v11M10 10h4M10 14h4M10 17.5h4',
  sealmaster: 'M12 21a9 9 0 100-18 9 9 0 000 18zM12 6.5v11M6.5 12h11M8.2 8.2l7.6 7.6M15.8 8.2l-7.6 7.6',
  medic: 'M10 4h4v6h6v4h-6v6h-4v-6H4v-4h6z',
  formation: 'M12 3l9 16H3L12 3zM12 3v16M7.5 11h9M5.3 15h13.4',
};
export function jobIcon(job, size = 18) {
  const p = JOB_PATHS[job] || JOB_PATHS.artificer;
  return `<svg class="ico job-ico" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${p}"/></svg>`;
}
