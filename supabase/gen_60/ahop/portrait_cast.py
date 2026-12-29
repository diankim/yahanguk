CAST_60 = [
    ('ulmok', '술사 울목', 'q60_3'),
    ('jaekkot', '술사 재꽃', 'q60_4'),
    ('dongsal', '술사 동살', 'q60_5'),
    ('gounsil', '술사 고운실', 'q60_6'),
]
BIOS_60 = {
    'ulmok': '방벽에 넋을 묶었던 일곱 술사 가운데 부름을 연구한 사람입니다. 목소리가 크고 쉽게 감동하며, 노래를 좋아하지만 잘하지는 못합니다. 일행의 밥과 잠자리를 먼저 챙깁니다.',
    'jaekkot': '남은 것을 안전하게 흩어 보내는 법을 연구한 술사입니다. 웃음이 많고 맛있는 음식을 좋아하며, 물건에 미련이 없어 남의 것까지 버리곤 합니다.',
    'dongsal': '시간을 연구한 술사입니다. 일곱 가운데 가장 성급하고 승부욕이 강해, 내기에 지고도 「내가 맞았지!」부터 외칩니다.',
    'gounsil': '이름과 귀속을 연구한 술사입니다. 남의 생일과 좋아하는 음식을 잘 기억하고, 바느질과 옷 짓기를 즐깁니다. 고집이 셉니다.',
}

if __name__ == '__main__':
    import os
    src = os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools', 'portrait_art', 'src')
    for k, name, q in CAST_60:
        have = [s for s in ('dot', 'ill') if os.path.exists(os.path.join(src, f'{k}_{s}.webp'))]
        print(k, name, q, '그림 있음' if len(have) == 2 else f'그림 없음({", ".join(s for s in ("dot", "ill") if s not in have)})')
