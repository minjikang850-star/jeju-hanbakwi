-- 005_coast_hidden.sql — 관리자가 해안·포구를 "숨김"(되돌릴 수 있는 삭제)으로 뺄 수 있게
-- Supabase 대시보드 > SQL Editor 에서 004 다음에 실행합니다. (여러 번 실행해도 안전)
--
-- 왜 진짜로 지우지 않나: 사용자가 저장한 바당길 · 찜이 장소 번호를 가리키고 있어서,
-- 지우면 되돌릴 수 없고 번호가 비어 버립니다. 숨기면 공개 목록 · 지도 · 챗봇에서만 빠지고 언제든 되살립니다.
-- 주의: 서버(api)는 이 칸이 있다고 보고 질의합니다. 운영 DB 에 먼저 실행한 뒤 서버를 배포하세요.

alter table public.coast_places add column if not exists hidden boolean not null default false;
