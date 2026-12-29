# 운영 DB 복제(로컬 PostgreSQL 16) — 읽기 전용 SELECT로만

운영 DB 접속 문자열이 없으므로 Supabase 연결 도구(execute_sql)로 SELECT 결과를 받아 로컬에 다시 짓는다. 운영에 쓰는 것은 하나도 없다.

1. `python3 queries.py roles|schema|triggers|count` · `python3 queries.py funcs 1 600`(601 1200 · 1201 9999) · `python3 queries.py data <표[:where]> …`가 운영에서 돌릴 SELECT 하나를 찍는다. 결과는 칸 하나(d)에 SQL 글이나 `@@표\t<json 배열>` 줄이고, 결과가 커서 도구가 파일로 떨구게 `pad` 칸을 덧붙인다.
2. 큰 표는 plan.py BIG(최근 줄·상위 캐릭터 넷만)·SPLIT(world_quest_steps 나눔)을 따른다. `python3 plan.py <count 결과>`가 묶음을 짠다(한 번 결과 5MB 안쪽 — 그 위로는 도구 연결이 끊김).
3. 받은 결과 파일을 raw/<이름>.txt로 옮기고 d 칸을 raw/<이름>.sql로 꺼냄(roles·schema·f1~f3·trig·count, 자료는 d*·p*·q*·r* 이름).
4. `python3 build.py <raw> <out>` → out/10_roles … 80_triggers.sql. PG17 전용(MAINTAIN·pg_maintain)은 뺌, auth·realtime·cron 표는 기본 키만·not null 없이, auth.users는 id·만든 때만(전자 우편은 지운 값).
5. `./restore.sh <out> yh60`(소켓 기본 /var/lib/postgresql/pg60, 포트 55460) → 그 뒤 `createdb -T yh60 yh60_test`.

stubs.sql: 확장(pgcrypto·uuid-ossp·pg_stat_statements, extensions 스키마), auth.uid/role/email/jwt, realtime.send(보낸 주제를 yh.rt_sent 설정에 적기만)·topic·messages, cron.schedule/unschedule.

운영 자료·전자 우편이 든 raw·out은 저장소에 올리지 않는다(세션 작업 공간에만).
