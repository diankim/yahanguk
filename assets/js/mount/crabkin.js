import { crab } from './crab.js';

export const CRAB_KIN = {
  sg_coral_crab: ['산호석 소라게', 2, {
    body: ['#8fa6a8', '#62807e', '#46605e', '#2e4240'], leg: ['#86a0a0', '#5c7a78', '#40595a', '#2a3c3c'], legf: ['#5c7674', '#46605e', '#34494a', '#223232'],
    joint: '#c9d4cc', tip: '#2a1e18', claw: ['#bcb8ac', '#928e80', '#6c685e', '#48453f'], clawf: ['#8a8678', '#6c685e', '#55524a', '#3a3834'], crust: ['#f4f0e6', '#dcd4c4'],
    stalk: '#46605e', eye: '#14181a', feeler: '#a8b8b0',
    coral: ['#fbf7ee', '#e8e0d0', '#c8bea8', '#968a74'], pore: ['#b0a48c', '#d8ccb4'], branch: ['#ffffff', '#f6f0e4', '#e2d8c4', '#b8ac94'],
    thread: ['#fff4c0', '#f0d070', '#b8902e'], mat: ['#d8c48c', '#b8a066', '#8a7444', '#5e4e2c'], rope: '#7a5a34', ropek: '#4e3820', sand: '#d8ccb0',
  }],
};
export const crabKinFn = id => { const [, , P] = CRAB_KIN[id]; return f => crab(f, P); };
