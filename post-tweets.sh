#!/bin/bash
# post-tweets.sh - 自动发推特工具
# 用法: bash post-tweets.sh [tweets文件路径]
# 默认读取 ~/Desktop/tweets.txt，每行一条推文
# 每发完一条就从文件中删除，避免重复发送

TWEETS_FILE="${1:-$HOME/Desktop/tweets.txt}"

if [ ! -f "$TWEETS_FILE" ]; then
  echo "错误: 找不到文件 $TWEETS_FILE"
  echo "用法: bash post-tweets.sh [tweets文件路径]"
  exit 1
fi

posted=0
failed=0

while [ -s "$TWEETS_FILE" ]; do
  # 读取第一行
  line=$(head -n1 "$TWEETS_FILE")

  # 跳过空行：直接删除并继续
  trimmed=$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  if [ -z "$trimmed" ]; then
    sed -i '1d' "$TWEETS_FILE"
    continue
  fi

  preview=$(echo "$trimmed" | cut -c1-50)
  echo "正在发送: ${preview}$([ ${#trimmed} -gt 50 ] && echo '...')"

  # 写入单条推文到 dev-browser 临时目录
  echo "$line" > ~/.dev-browser/tmp/current-tweet.txt

  # 发送推文
  dev-browser --connect --timeout 60 <<'SCRIPT' 2>&1
const tweet = (await readFile("current-tweet.txt")).trim();
if (!tweet) {
  console.log("EMPTY");
}

const tabs = await browser.listPages();
const xTab = tabs.find(t => t.url && t.url.includes("x.com"));

let page;
if (xTab) {
  page = await browser.getPage(xTab.id);
  if (!page.url().includes("x.com/home")) {
    await page.goto("https://x.com/home", { waitUntil: "domcontentloaded" });
    await page.waitForTimeout(3000);
  }
} else {
  page = await browser.newPage();
  await page.goto("https://x.com/home", { waitUntil: "domcontentloaded" });
  await page.waitForTimeout(5000);
}

// 点击输入框并输入
const textbox = page.locator('[data-testid="tweetTextarea_0"]');
await textbox.waitFor({ state: "visible", timeout: 10000 });
await textbox.click();
await page.waitForTimeout(300);
await page.keyboard.type(tweet, { delay: 5 });
await page.waitForTimeout(1000);

// 点击发布
await page.locator('[data-testid="tweetButtonInline"]').click();

// 等待文本框清空 = 发送成功
await page.waitForFunction(() => {
  const el = document.querySelector('[data-testid="tweetTextarea_0"]');
  return el && el.textContent.trim().length === 0;
}, { timeout: 15000 });

console.log("OK");
SCRIPT

  if [ $? -eq 0 ]; then
    sed -i '1d' "$TWEETS_FILE"
    posted=$((posted + 1))
    echo "  -> 已发送并从文件删除"
  else
    failed=$((failed + 1))
    echo "  -> 发送失败，推文保留在文件中"
    break
  fi

  # 如果文件还有内容，等待 5 秒再发下一条
  if [ -s "$TWEETS_FILE" ]; then
    sleep 5
  fi
done

echo ""
echo "============================="
echo "完成! 成功: $posted, 失败: $failed"
if [ -s "$TWEETS_FILE" ]; then
  remaining=$(grep -c . "$TWEETS_FILE")
  echo "剩余未发送: $remaining 条"
fi
