const titleElement = document.getElementById("title");
const saveButton = document.getElementById("save");
let currentTab = null;

browser.tabs.query({ active: true, currentWindow: true }).then((tabs) => {
  currentTab = tabs[0] || null;
  if (!currentTab || !currentTab.url) {
    titleElement.textContent = "このページは保存できません";
    return;
  }
  titleElement.textContent = currentTab.title || currentTab.url;
  saveButton.disabled = false;
});

saveButton.addEventListener("click", () => {
  if (!currentTab || !currentTab.url) return;
  // URLSearchParamsは空白を+に変換し、Swift側で戻らないため手動で組む。
  const params =
    "url=" + encodeURIComponent(currentTab.url) +
    "&title=" + encodeURIComponent(currentTab.title || "");
  // 無料Apple IDではApp Groupsが使えないため、URLスキームで本体アプリへ渡す。
  window.location.href = "offlinesaver://add?" + params;
});
