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
  const params = new URLSearchParams({
    url: currentTab.url,
    title: currentTab.title || ""
  });
  // 無料Apple IDではApp Groupsが使えないため、URLスキームで本体アプリへ渡す。
  window.location.href = "offlinesaver://add?" + params.toString();
});
