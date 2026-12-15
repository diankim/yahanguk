import { boat } from './boat.js';

const water = ['#bfe4f4', '#6aa8cc', '#3e7aa0'];
export const BOAT_KIN = {
  moonless_boat: ['달 없는 배', 2, { hull: ['#4a4656', '#2e2b38', '#201e28', '#141219'], rim: '#6a6680', cushion: ['#3a3646', '#2a2734', '#1e1c26', '#141219'], water: ['#9aa8c8', '#4a5a7a', '#2c3850'], mistC: '#d8dce6', mistC2: '#f0f2f6', mast: '#3a3646' }, { mist: true }],
  dh_wave_skiff: ['물너울 쪽배', 2, { hull: ['#7ac8d8', '#4a9ab0', '#2e7088', '#1c4c60'], rim: '#e8f6fa', foam: '#c8eef8', cushion: ['#f0e0b0', '#d8c088', '#a8905a', '#786438'], water }, { wave: true, eye: true }],
  river_skiff: ['수향 나룻배', 3, { hull: ['#c89a64', '#a07444', '#7c5430', '#56381e'], rim: '#e0b880', cushion: ['#d8c088', '#b89c60', '#8a7040', '#5e4c28'], mast: '#7c5430', water }, { seats: 3, pole: true, w: 100 }],
  rb_mount_pado: ['야자 돛배', 4, { hull: ['#d0a870', '#a8804a', '#80602e', '#58401a'], rim: '#f0d098', cushion: ['#5ab0a0', '#3a8a7c', '#286a5e', '#1a4a42'], mast: '#80602e', mastd: '#58401a', sailT: ['#d8d090', '#b8b064', '#8a8440', '#5e5a26'], water }, { seats: 4, sail: true, w: 104 }],
  fm_river_alliance: ['화방선', 4, { hull: ['#c84a3a', '#a03428', '#78241c', '#501610'], rim: '#f0c060', cushion: ['#f0c870', '#d8a848', '#a87c2c', '#785618'], back: ['#e8d8b8', '#cbb896', '#a89676', '#807054'], roof: ['#3a5a8a', '#2a4670', '#1e3454', '#14223a'], post: '#78241c', gold: '#f0c060', water }, { seats: 4, roof: true, lamps: true, w: 108 }],
  nk_outrigger: ['산호 날개배', 3, { hull: ['#f0a890', '#d47a64', '#a85848', '#7a3c30'], rim: '#fff0e0', cushion: ['#f0e0b0', '#d8c088', '#a8905a', '#786438'], mast: '#a85848', water }, { seats: 3, pole: true, w: 100 }],
};
export const boatKinFn = id => { const [, , P, o] = BOAT_KIN[id]; return f => boat(f, P, o); };
