# codex

## 将代码推送到 GitHub 的步骤

以下命令假定你已经在本地初始化了 Git 仓库，并且当前目录就是项目根目录。

1. **检查当前状态**
   ```bash
   git status
   ```

2. **添加远程仓库（仅需首次配置）**
   ```bash
   git remote add origin git@github.com:<your-username>/<your-repo>.git
   # 如果已存在同名远程，可用 git remote set-url origin <url> 更新地址
   ```

3. **拉取远程主分支以避免冲突（可选但推荐）**
   ```bash
   git fetch origin
   git pull origin main  # 或 master，取决于远程默认分支
   ```

4. **添加文件并提交**
   ```bash
   git add .
   git commit -m "feat: add chip-seq analysis pipeline"
   ```

5. **推送到远程分支**
   ```bash
   git push -u origin main  # 如需推送到其他分支，替换 main 为分支名
   ```

> 使用 HTTPS 方式推送可将远程地址替换为 `https://github.com/<your-username>/<your-repo>.git`。