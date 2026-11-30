import { act, ask } from './core.js';
import { PARTY } from './rules.js';

export async function acceptPartyInvite(inviteId) {
  try { return await act('world_party_accept', { p_invite_id: inviteId, p_switch: false }); }
  catch (e) {
    if (e?.hint !== 'in_party') throw e;
    if (!(await ask(PARTY.switchAsk, { title: '파티 옮기기', ok: '떠나고 합류하기', danger: true }))) return null;
    return act('world_party_accept', { p_invite_id: inviteId, p_switch: true });
  }
}
