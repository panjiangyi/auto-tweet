# Auto Tweet

用脚本自动发推特。不需要 API Key，不用申请开发者账号，直接操控你自己的浏览器发推。

**原理：** 通过 [dev-browser](https://github.com/SawyerHood/dev-browser) 连接你已登录的 Chrome，模拟真人输入和点击来发布推文。

**特点：**
- 零配置 — 不需要 Twitter API Key，不用申请开发者账号
- 模拟真人 — 逐字输入，随机间隔，不是机器行为
- 断点续传 — 发完一条删一条，中断后接着上次的进度继续
- 两种模式 — 立即发送 or 定时发送（每半小时左右一条）

**快速开始：**
```bash
# 1. 准备推文（每行一条）
echo "Hello World!" > ~/Desktop/tweets.txt
echo "这是第二条推文" >> ~/Desktop/tweets.txt

# 2. 立即发送
bash post-tweets.sh

# 或者定时发送（每 25~35 分钟一条）
bash schedule-tweets.sh
```

## 前置条件

1. **Chrome 浏览器**已登录 X 账号，并开启了远程调试端口：
   ```bash
   google-chrome --remote-debugging-port=9222
   ```
   如果你的 Chrome 已经在运行，需要先关闭再带参数重启。

2. **dev-browser** 已安装：https://github.com/SawyerHood/dev-browser

3. 确认 dev-browser 能连接到 Chrome：
   ```bash
   dev-browser --connect --timeout 5 <<'EOF'
   const tabs = await browser.listPages();
   console.log(JSON.stringify(tabs.map(t => t.url)));
   EOF
   ```
   能看到打开的标签页列表就说明连接正常。

## 准备推文

在桌面创建 `tweets.txt`，每行一条推文：

```
第一条推文内容
第二条推文内容 #hashtag
第三条推文内容
```

- 空行会被自动跳过
- 每条推文不要超过 X 的字数限制（280 字符）

## 使用方式

### 方式一：立即发送全部推文

```bash
bash ~/Documents/sidework/automatically-tweet/post-tweets.sh
```

发完一条就从文件中删除，避免重复。发送失败的推文会保留在文件中。

也可以指定其他文件：

```bash
bash ~/Documents/sidework/automatically-tweet/post-tweets.sh /path/to/tweets.txt
```

### 方式二：定时发送（推荐）

```bash
bash ~/Documents/sidework/automatically-tweet/schedule-tweets.sh
```

每 25\~35 分钟发一条，间隔随机，模拟真人行为。

- 前台运行，`Ctrl+C` 可随时停止
- 中断后重新运行会接着上次的进度继续
- 发送失败会 1 分钟后自动重试

如果想放到后台运行：

```bash
nohup bash ~/Documents/sidework/automatically-tweet/schedule-tweets.sh > tweet-log.txt 2>&1 &
```

查看日志：`tail -f tweet-log.txt`

## 文件说明

| 文件 | 说明 |
|------|------|
| `post-tweets.sh` | 立即连续发送所有推文 |
| `schedule-tweets.sh` | 定时发送，每半小时左右一条 |

## 常见问题

**Q: 提示 "错误: 找不到文件"**
A: 默认读取 `~/Desktop/tweets.txt`，确保文件存在，或传入文件路径参数。

**Q: 提示连接失败 / 找不到 x.com 标签页**
A: 确认 Chrome 是用 `--remote-debugging-port=9222` 启动的，并且已登录 X。

**Q: 推文发送失败**
A: 推文会保留在 `tweets.txt` 中不会被删除，修复问题后重新运行即可。
