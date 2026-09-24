/**
 * 리뷰봇 상태 확인
 *
 *   확인.bat 을 두 번 누르면 이것이 돕니다.
 *   직접 돌리려면:  node tools/check.js
 *
 * ══════════════════════════════════════════════════════════
 *  왜 .bat 이 아니라 여기서 판정하나 (2026-09-25)
 *
 *  이날 .bat 으로 만든 진단이 세 번 틀렸습니다.
 *    ① 안내문에 느낌표를 썼더니 cmd 가 변수로 읽어 명령어가 깨짐
 *    ② curl 이 연결됐는지를 errorlevel 로만 봐서,
 *       아무도 없는데 「크롬이 떠 있다」고 판정
 *    ③ 「사장님 크롬에 붙는다」와 「세션이 없다」가 동시에 나와 서로 모순
 *
 *  cmd 는 글자 다루기가 약해서 조금만 복잡해지면 이런 일이 납니다.
 *  node 는 이미 깔려 있고 봇이 쓰는 도구입니다. 여기서 판정하는 게 맞습니다.
 * ══════════════════════════════════════════════════════════
 */
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const 여기 = path.dirname(fileURLToPath(import.meta.url));
const 뿌리 = path.resolve(여기, "..");
const PORT = 9222;

const 줄 = (s = "") => console.log(s);
const 칸 = (t) => { 줄(); 줄("=".repeat(58)); 줄("  " + t); 줄("=".repeat(58)); 줄(); };

async function 포트에_묻기(경로) {
  // ⚠️ 연결됐는지가 아니라 「크롬이 맞는지」를 내용으로 봅니다.
  //    2026-09-25 에 이걸 안 해서 아무도 없는 포트를 크롬이라고 했습니다.
  try {
    const r = await fetch(`http://127.0.0.1:${PORT}${경로}`, { signal: AbortSignal.timeout(3000) });
    if (!r.ok) return null;
    return await r.json();
  } catch {
    return null;
  }
}

async function main() {
  칸("리뷰봇 상태 확인");

  // ── 1. 포트에 크롬이 있나 ────────────────────────────
  const 버전 = await 포트에_묻기("/json/version");
  const 크롬있음 = !!(버전 && 버전.Browser);

  줄("[1] 봇이 붙을 크롬");
  if (!크롬있음) {
    줄("    [X] 포트 " + PORT + " 에 크롬이 없습니다");
    줄("        -> 크롬켜기.bat 을 두 번 누르세요");
  } else {
    줄("    OK  " + 버전.Browser);
  }
  줄();

  // ── 2. 어느 크롬인가 ────────────────────────────────
  줄("[2] 그 크롬에 무엇이 열려 있나");
  let 네이버탭 = false;
  if (!크롬있음) {
    줄("    - 크롬이 없어 건너뜁니다");
  } else {
    const 탭들 = (await 포트에_묻기("/json/list")) || [];
    const 페이지 = 탭들.filter((t) => t.type === "page");
    네이버탭 = 페이지.some((t) => String(t.url).includes("naver"));

    if (!페이지.length) {
      줄("    [주의] 열린 탭이 없습니다");
    } else if (네이버탭) {
      줄("    OK  네이버 탭이 있습니다");
    } else if (페이지.every((t) => String(t.url).startsWith("about:"))) {
      줄("    [X] 빈 탭(about:blank)뿐입니다");
      줄("        봇이 스스로 띄운 크롬으로 보입니다. 네이버 로그인이 없습니다");
      줄("        -> 크롬을 전부 닫고 크롬켜기.bat 을 실행하세요");
    } else {
      줄("    [주의] 네이버 탭이 없습니다 (탭 " + 페이지.length + "개)");
    }
    페이지.slice(0, 4).forEach((t) => 줄("        · " + String(t.url).slice(0, 62)));
  }
  줄();

  // ── 3. 붙는 방식 ────────────────────────────────────
  줄("[3] 붙는 방식");
  const env파일 = path.join(뿌리, ".env");
  if (!fs.existsSync(env파일)) {
    줄("    [X] .env 가 없습니다");
  } else {
    const env = fs.readFileSync(env파일, "utf8");
    const m = env.match(/^CHROME_DEBUG_PORT\s*=\s*(\S+)/m);
    if (m && m[1]) {
      줄("    OK  평소 쓰는 크롬에 붙습니다 (포트 " + m[1] + ")");
      줄("        이 방식이라야 네이버가 사람으로 봅니다");
    } else {
      줄("    [주의] CHROME_DEBUG_PORT 가 없습니다");
      줄("        봇 전용 프로필로 띄웁니다");
      줄("        -> 2026-09-07 에 이 방식이 막혀서 고생했습니다");
    }
  }
  줄();

  // ── 4. 무엇을 하면 되나 ─────────────────────────────
  칸("무엇을 하면 되나");

  if (!크롬있음) {
    줄("  1. 크롬켜기.bat 을 두 번 누르세요");
    줄("  2. 뜬 크롬에서 new.smartplace.naver.com 을 열어");
    줄("     리뷰가 보이는지 확인하세요");
    줄("  3. node auto-reply.js");
  } else if (!네이버탭) {
    줄("  1. 그 크롬에서 new.smartplace.naver.com 을 여세요");
    줄("     리뷰가 안 보이면 거기서 바로 로그인하시면 됩니다");
    줄("  2. node auto-reply.js");
  } else {
    줄("  크롬은 준비됐습니다.");
    줄();
    줄("  node auto-reply.js");
    줄();
    줄("  여기서 「로그인이 풀렸다」가 나오면,");
    줄("  그 크롬에서 new.smartplace.naver.com 을 직접 열어보세요.");
    줄("  ⚠️ 리뷰가 안 보이면 그냥 로그인이 풀린 것입니다. 가장 흔한 경우입니다");
  }
  줄();
  줄("  ⚠️ 그 크롬 창은 닫지 마세요. 최소화는 괜찮습니다.");
  줄();
}

main().catch((e) => {
  줄();
  줄("확인 중 오류: " + e.message);
  줄();
});
