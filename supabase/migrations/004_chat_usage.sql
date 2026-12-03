-- 004_chat_usage.sql — 바당 도우미(챗봇) 사용 기록
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 001 ~ 003 을 먼저 실행한 뒤에 실행합니다.

-- POST /coast/chat 이 답을 하나 돌려줄 때마다 서버가 한 줄씩 적습니다. 무료 3번 · 속도 제한을 세는 데 씁니다.
-- 질문 글 · 답 · AI 키는 적지 않습니다. "누가 · 언제 · 어느 키로"만 적습니다.
create table if not exists public.chat_usage (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references auth.users (id) on delete cascade,
  key_source  text not null check (key_source in ('server', 'user')),   -- server: 서버 키(무료 횟수) / user: 내 키
  created_at  timestamptz not null default now()
);

-- "이 사람의 최근 기록"을 빨리 셉니다.
create index if not exists chat_usage_user_idx on public.chat_usage (user_id, created_at desc);

-- 화면은 이 표를 직접 읽지 못합니다. 서버(service_role)만 읽고 씁니다.
alter table public.chat_usage enable row level security;
revoke all on public.chat_usage from anon, authenticated;
grant  all on public.chat_usage to service_role;

-- PostgREST(Supabase 의 API)가 새 표를 바로 알아보게 합니다.
notify pgrst, 'reload schema';
