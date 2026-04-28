#!/bin/bash
# schedule-tweets.sh - 定时发推，每半小时左右发一条，间隔随机
# 用法: bash schedule-tweets.sh [tweets文件路径]
# 默认读取 ~/Desktop/tweets.txt
# 前台运行，Ctrl+C 停止

TWEETS_FILE="${1:-$HOME/Desktop/tweets.txt}"

if [ ! -f "$TWEETS_FILE" ]; then
  echo "错误: 找不到文件 $TWEETS_FILE"
  exit 1
fi

remaining=$(grep -c '.' "$TWEETS_FILE")
if [ "$remaining" -eq 0 ]; then
  echo "tweets.txt 为空，没有推文需要发送"
  exit 0
fi

echo "============================="
echo " 定时发推已启动"
echo " 推文数量: $remaining"
echo " 间隔: 25~35 分钟（随机）"
echo " Ctrl+C 停止"
echo "============================="

posted=0
skipped=0

while [ -s "$TWEETS_FILE" ]; do
  # 跳过开头空行
  while [ -s "$TWEETS_FILE" ] && [ -z "$(head -n1 "$TWEETS_FILE" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')" ]; do
    sed -i '1d' "$TWEETS_FILE"
  done

  [ ! -s "$TWEETS_FILE" ] && break

  line=$(head -n1 "$TWEETS_FILE")
  trimmed=$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  [ -z "$trimmed" ] && continue

  # 当前时间
  now=$(date '+%H:%M:%S')
  preview=$(echo "$trimmed" | cut -c1-50)
  remaining=$(grep -c '.' "$TWEETS_FILE")

  echo ""
  echo "[$now] 第 $((posted + 1)) 条，剩余 $remaining 条"
  echo "  内容: ${preview}$([ ${#trimmed} -gt 50 ] && echo '...')"

  # 写入临时文件
  echo "$line" > ~/.dev-browser/tmp/current-tweet.txt

  # 发送
  output=$(dev-browser --connect --timeout 60 <<'SCRIPT' 2>&1
const tweet = (await readFile("current-tweet.txt")).trim();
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

const textbox = page.locator('[data-testid="tweetTextarea_0"]');
await textbox.waitFor({ state: "visible", timeout: 10000 });
await textbox.click();
await page.waitForTimeout(300);
await page.keyboard.type(tweet, { delay: 5 });
await page.waitForTimeout(1000);
await page.locator('[data-testid="tweetButtonInline"]').click();

await page.waitForFunction(() => {
  const el = document.querySelector('[data-testid="tweetTextarea_0"]');
  return el && el.textContent.trim().length === 0;
}, { timeout: 15000 });

console.log("OK");
SCRIPT
  )

  if echo "$output" | grep -q "OK"; then
    sed -i '1d' "$TWEETS_FILE"
    posted=$((posted + 1))
    echo "  -> 已发送"
  else
    echo "  -> 发送失败: $output"
    echo "  推文保留，1 分钟后重试"
    sleep 60
    continue
  fi

  # 检查是否还有推文
  if [ -s "$TWEETS_FILE" ]; then
    # 随机间隔 25~35 分钟
    wait_min=$((RANDOM % 11 + 25))
    wait_sec=$((wait_min * 60 + RANDOM % 60))
    next_time=$(date -d "+${wait_sec} seconds" '+%H:%M:%S')
    echo "  等待 ${wait_min} 分钟，下次发送时间: $next_time"
    sleep "$wait_sec"
  fi
done

echo ""
echo "============================="
echo "全部完成! 共发送 $posted 条"
echo "============================="
