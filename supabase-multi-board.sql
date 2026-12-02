-- ==========================================================
-- Leo's Padlet: 패들렛 여러 개 만들기 업그레이드
-- Supabase 대시보드 > SQL Editor 에 붙여넣고 한 번 실행하세요.
-- ※ 기존 데이터는 지우지 않습니다. 지금 있는 컬럼·항목은 모두 1번 패들렛으로 들어갑니다.
-- ==========================================================

-- 1) 보드를 여러 개 만들 수 있게: "한 줄만" 제약 제거, id 자동 번호
alter table padlet_board drop constraint if exists padlet_board_single_row;
create sequence if not exists padlet_board_id_seq owned by padlet_board.id;
select setval('padlet_board_id_seq', greatest((select coalesce(max(id), 1) from padlet_board), 1));
alter table padlet_board alter column id set default nextval('padlet_board_id_seq');
alter table padlet_board add column if not exists created_at timestamptz not null default now();
grant usage, select on sequence padlet_board_id_seq to authenticated;

-- 2) 컬럼이 어느 보드 소속인지 기록 (기존 컬럼은 모두 1번 보드)
alter table padlet_columns add column if not exists board_id int references padlet_board(id) on delete cascade;
update padlet_columns set board_id = 1 where board_id is null;
alter table padlet_columns alter column board_id set not null;
create index if not exists padlet_columns_board_id_idx on padlet_columns(board_id);

-- 3) 관리자만 보드 만들기/삭제 (읽기·수정 정책은 기존 그대로)
drop policy if exists "board admin insert" on padlet_board;
drop policy if exists "board admin delete" on padlet_board;
create policy "board admin insert" on padlet_board for insert to authenticated with check (is_padlet_admin());
create policy "board admin delete" on padlet_board for delete to authenticated using (is_padlet_admin());
