/**
 * 포트 9222 에 진짜 크롬이 있나 (크롬켜기.bat 이 씁니다)
 *
 * ⚠️ 2026-09-25 — .bat 에서 curl 의 errorlevel 로만 보다가
 *    아무도 없는 포트를 「크롬이 떠 있다」고 판정했습니다.
 *    응답 내용을 봐야 합니다.
 *
 * 나가는 값:  0 = 크롬 + 네이버 탭   1 = 크롬만   2 = 없음
 */
const PORT = 9222;
try {
  const r = await fetch(`http://127.0.0.1:${PORT}/json/list`, { signal: AbortSignal.timeout(3000) });
  if (!r.ok) process.exit(2);
  const 탭 = await r.json();
  if (!Array.isArray(탭)) process.exit(2);          // 크롬이 아닌 무언가
  const 페이지 = 탭.filter(t => t.type === 'page');
  process.exit(페이지.some(t => String(t.url).includes('naver')) ? 0 : 1);
} catch {
  process.exit(2);
}
