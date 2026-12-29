const AHOP = {
  DKIT: {
    bera: { body: 0.35, big: ['tom', 41, 0.6, 0.85], mid: ['tom', 52, 0.35, 0.8], small: ['woodblock', 74, 0.25, 0.5] },
  },
  DRUM: {
    bera: { main: [[0, 0.8, 'big'], [0.75, 0.3, 'small'], [1.5, 0.55, 'mid'], [2.25, 0.25, 'small'], [3, 0.65, 'big'], [3.5, 0.3, 'small']],
      alt: [[0, 0.75, 'big'], [1.5, 0.5, 'mid'], [2, 0.3, 'small'], [3, 0.6, 'mid'], [3.5, 0.35, 'small']],
      fill: [[0, 0.8, 'big'], [1.5, 0.55, 'mid'], [2.5, 0.45, 'mid'], [3, 0.7, 'big'], [3.25, 0.45, 'small'], [3.5, 0.6, 'mid'], [3.75, 0.5, 'small']] },
    b_bera: { main: [[0, 1, 'big'], [0.5, 0.35, 'small'], [0.75, 0.35, 'small'], [1.5, 0.75, 'mid'], [2, 0.4, 'small'], [2.5, 0.35, 'small'], [3, 0.9, 'big'], [3.5, 0.55, 'mid']],
      alt: [[0, 1, 'big'], [0.75, 0.4, 'small'], [1.5, 0.7, 'mid'], [2.25, 0.4, 'small'], [3, 0.85, 'big'], [3.25, 0.4, 'small'], [3.5, 0.6, 'mid'], [3.75, 0.4, 'small']],
      fill: [[0, 1, 'big'], [1, 0.6, 'mid'], [1.5, 0.7, 'mid'], [2, 0.75, 'big'], [2.5, 0.6, 'mid'], [3, 0.85, 'big'], [3.25, 0.6, 'mid'], [3.5, 0.8, 'big'], [3.75, 0.7, 'mid']] },
  },
  PROFILES: {
    ahop: { tonic: 57, mode: 'minor', prog: 'tango', bpm: 58, meter: 4, rhy: 'oblivion', lead: 'flute', lead2: 'shanai', counter: 'harp', arp: 'kalimba', accIns: 'harp', acc: 'tango',
      acc2: 'raindrop', acc2Ins: 'kalimba', acc2Oct: 7, acc2Len: 1.2, acc2Vol: 0.45, bass: 'tango', bassIns: 'cello', bassOct: -7, gong: ['tubular', -14, 0.5],
      drum: 'bera', kit: 'bera', drumIn: ['B', 'A3'], pad: 'open', padIns: 'choir', padOct: -7, padVol: 0.45, bell: 0.25, bellIns: 'tinkle', tremIns: 'harp', soft: 0.85,
      bt: { bpm: 76, soft: 0.9, rhy: 'oblivion2', lead: 'shanai', lead2: 'flute', counter: 'harp', arp: 'kalimba', accIns: 'harp', acc: 'tango8', acc2: 'raindrop', acc2Ins: 'kalimba', acc2Oct: 7, acc2Len: 0.8, acc2Vol: 0.35,
        bass: 'tango', bassIns: 'cello', bassOct: -7, gong: ['tubular', -14, 0.65], drum: 'b_bera', kit: 'bera', pad: 'light', padIns: 'choir', bell: 0.2, bellIns: 'tinkle', tremIns: 'harp',
        form: [F('A', 'lead', 0.85), F('B', 'lead2', 0.95, { duet: 'shanai', trem: true }), F('A2', 'lead', 0.9, { oct: -7, echo: 'kalimba' })] },
      form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.55), F('A2', 'lead', 0.62, { echo: 'shanai' }), F('B', 'lead2', 0.75, { oct: -7, duet: 'flute' }), F('A3', 'lead', 0.52, { echo: 'kalimba' }), F('bridge', 0, 0.35, { n: 1 })],
      mix: { lead2: 'koto', counter: 'koto', acc: 'dance3', meter: 3, bass: 'waltz', bpm: 66, drum: null },
      lit: { mode: 'dorian', prog: 'minor', bpm: 72, rhy: 'calm', counter: 'koto', acc: 'calm', bass: 'half', pad: 'sustain', bell: 0.4, soft: 0.92,
        form: [F('intro', 0, 0.35, { n: 2 }), F('A', 'lead', 0.6, { echo: 'kalimba' }), F('B', 'lead2', 0.72, { duet: 'koto' }), F('A3', 'lead', 0.62, { trem: true })] } },
  },
};
