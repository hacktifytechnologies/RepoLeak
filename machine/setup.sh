#!/bin/bash
set -e

echo "[*] Waiting for apt lock to be released..."
while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
    echo "[-] Waiting for other apt processes to finish..."
    sleep 2
done

echo "[*] Installing dependencies..."
# [PRE-INSTALLED] package index update
# apt update -qq
# [PRE-INSTALLED] apache2 php php-mysql git docker.io wget curl unzip openssh-server
# apt install -y apache2 php php-mysql git docker.io wget curl unzip openssh-server

echo "[*] Enabling services..."
systemctl enable apache2 docker ssh 2>/dev/null || true
systemctl start apache2 docker 2>/dev/null || true

if command -v service >/dev/null 2>&1; then
    service ssh start 2>/dev/null || true
else
    systemctl start ssh 2>/dev/null || true
fi

echo "[*] Setting up realistic SecureCorp Dev Portal..."
mkdir -p /var/www/html/{assets,api,logs,config,.git/logs}

# ============================================================
# INDEX.PHP — Dashboard
# ============================================================
cat << 'EOF' > /var/www/html/index.php
<?php session_start(); ?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>SecureCorp Dev Portal</title>
    <link rel="stylesheet" href="/assets/style.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@300;400;500;600&display=swap" rel="stylesheet">
</head>
<body>
    <?php include '/var/www/html/assets/nav.php'; ?>
    <div class="page-wrapper">
        <div class="page-header">
            <div class="breadcrumb"><span>Portal</span><span class="sep">/</span><span class="active">Dashboard</span></div>
            <h1 class="page-title">Dashboard</h1>
            <p class="page-subtitle">Internal build environment for IAF modernization projects.</p>
        </div>

        <div class="status-bar">
            <div class="status-item online">
                <span class="dot"></span>
                <span>All systems operational</span>
            </div>
            <div class="status-time">Last checked: <span id="ts"></span></div>
        </div>

        <div class="cards-grid">
            <div class="card">
                <div class="card-icon">📦</div>
                <div class="card-value">1,247</div>
                <div class="card-label">Total Builds</div>
                <div class="card-trend up">↑ 4.2% this week</div>
            </div>
            <div class="card">
                <div class="card-icon">🔧</div>
                <div class="card-value">12</div>
                <div class="card-label">Active Services</div>
                <div class="card-trend neutral">→ No change</div>
            </div>
            <div class="card">
                <div class="card-icon">🕐</div>
                <div class="card-value">2h</div>
                <div class="card-label">Since Last Deploy</div>
                <div class="card-trend up">↑ v2.4.1-staging</div>
            </div>
            <div class="card">
                <div class="card-icon">🔐</div>
                <div class="card-value">3</div>
                <div class="card-label">Security Alerts</div>
                <div class="card-trend down">↓ Legacy auth active</div>
            </div>
        </div>

        <div class="panel-grid">
            <div class="panel">
                <div class="panel-header">
                    <span class="panel-title">Recent Activity</span>
                    <a href="/logs.php" class="panel-link">View all →</a>
                </div>
                <ul class="activity-list">
                    <li><span class="badge info">INFO</span><span class="act-msg">Container runtime initialized</span><span class="act-time">09:15</span></li>
                    <li><span class="badge debug">DEBUG</span><span class="act-msg">Mount point /custom/containerd registered</span><span class="act-time">09:16</span></li>
                    <li><span class="badge warn">WARN</span><span class="act-msg">Legacy auth module active (deprecated)</span><span class="act-time">09:17</span></li>
                    <li><span class="badge info">INFO</span><span class="act-msg">Git sync completed (commit: a1b2c3d4)</span><span class="act-time">09:18</span></li>
                </ul>
            </div>
            <div class="panel">
                <div class="panel-header">
                    <span class="panel-title">Quick Access</span>
                </div>
                <div class="quick-links">
                    <a href="/api/status.php" class="ql-btn">
                        <span class="ql-icon">⚡</span>
                        <span>API Status</span>
                    </a>
                    <a href="/config.php" class="ql-btn">
                        <span class="ql-icon">⚙️</span>
                        <span>Configuration</span>
                    </a>
                    <a href="/logs.php" class="ql-btn">
                        <span class="ql-icon">📋</span>
                        <span>System Logs</span>
                    </a>
                    <a href="/auth.php" class="ql-btn">
                        <span class="ql-icon">🔑</span>
                        <span>Authentication</span>
                    </a>
                </div>
            </div>
        </div>

        <div class="pipeline-panel">
            <div class="panel-header">
                <span class="panel-title">Build Pipeline</span>
                <span class="badge info">STAGING</span>
            </div>
            <div class="pipeline">
                <div class="pipeline-step done">
                    <div class="step-dot done"></div>
                    <div class="step-label">Source</div>
                    <div class="step-status">✓ Synced</div>
                </div>
                <div class="pipeline-line done"></div>
                <div class="pipeline-step done">
                    <div class="step-dot done"></div>
                    <div class="step-label">Build</div>
                    <div class="step-status">✓ Passed</div>
                </div>
                <div class="pipeline-line done"></div>
                <div class="pipeline-step active">
                    <div class="step-dot active"></div>
                    <div class="step-label">Test</div>
                    <div class="step-status">⟳ Running</div>
                </div>
                <div class="pipeline-line"></div>
                <div class="pipeline-step">
                    <div class="step-dot"></div>
                    <div class="step-label">Deploy</div>
                    <div class="step-status">— Pending</div>
                </div>
            </div>
        </div>
    </div>

    <script>
        const el = document.getElementById('ts');
        if (el) el.textContent = new Date().toLocaleTimeString();
    </script>
</body>
</html>
EOF

# ============================================================
# LOGS.PHP
# ============================================================
cat << 'EOF' > /var/www/html/logs.php
<?php
$logs = [
    ["2025-04-07 09:15:22", "INFO",  "Container runtime initialized"],
    ["2025-04-07 09:16:01", "DEBUG", "Mount point /custom/containerd registered"],
    ["2025-04-07 09:17:33", "WARN",  "Legacy auth module active (deprecated)"],
    ["2025-04-07 09:18:44", "INFO",  "Git sync completed (commit: a1b2c3d4)"],
];
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>System Logs — SecureCorp Dev Portal</title>
    <link rel="stylesheet" href="/assets/style.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@300;400;500;600&display=swap" rel="stylesheet">
</head>
<body>
    <?php include '/var/www/html/assets/nav.php'; ?>
    <div class="page-wrapper">
        <div class="page-header">
            <div class="breadcrumb"><span>Portal</span><span class="sep">/</span><span class="active">System Logs</span></div>
            <h1 class="page-title">System Logs</h1>
            <p class="page-subtitle">Real-time event stream from the build runtime.</p>
        </div>

        <div class="log-toolbar">
            <div class="log-filters">
                <button class="filter-btn active" onclick="filterLog('ALL', this)">ALL</button>
                <button class="filter-btn" onclick="filterLog('INFO', this)">INFO</button>
                <button class="filter-btn" onclick="filterLog('DEBUG', this)">DEBUG</button>
                <button class="filter-btn" onclick="filterLog('WARN', this)">WARN</button>
                <button class="filter-btn" onclick="filterLog('ERROR', this)">ERROR</button>
            </div>
            <span class="log-count"><?php echo count($logs); ?> entries</span>
        </div>

        <div class="log-terminal" id="logTerminal">
            <div class="terminal-header">
                <span class="terminal-dot red"></span>
                <span class="terminal-dot yellow"></span>
                <span class="terminal-dot green"></span>
                <span class="terminal-title">securecorp-runtime.log</span>
            </div>
            <div class="terminal-body" id="logBody">
                <?php foreach ($logs as $entry): ?>
                <div class="log-line" data-level="<?php echo $entry[1]; ?>">
                    <span class="log-ts"><?php echo $entry[0]; ?></span>
                    <span class="log-level <?php echo strtolower($entry[1]); ?>"><?php echo $entry[1]; ?></span>
                    <span class="log-msg"><?php echo htmlspecialchars($entry[2]); ?></span>
                </div>
                <?php endforeach; ?>
            </div>
        </div>
    </div>

    <script>
    function filterLog(level, btn) {
        document.querySelectorAll('.filter-btn').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        document.querySelectorAll('.log-line').forEach(line => {
            line.style.display = (level === 'ALL' || line.dataset.level === level) ? '' : 'none';
        });
    }
    </script>
</body>
</html>
EOF

# ============================================================
# CONFIG.PHP
# ============================================================
cat << 'EOF' > /var/www/html/config.php
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Configuration — SecureCorp Dev Portal</title>
    <link rel="stylesheet" href="/assets/style.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@300;400;500;600&display=swap" rel="stylesheet">
</head>
<body>
    <?php include '/var/www/html/assets/nav.php'; ?>
    <div class="page-wrapper">
        <div class="page-header">
            <div class="breadcrumb"><span>Portal</span><span class="sep">/</span><span class="active">Configuration</span></div>
            <h1 class="page-title">Configuration Panel</h1>
            <p class="page-subtitle">Environment and runtime settings for the staging cluster.</p>
        </div>

        <?php
        $configs = [
            ["Environment",    "staging",          "info",  "Current deployment target"],
            ["Runtime",        "containerized",    "info",  "Docker-based isolated environment"],
            ["Auth Backend",   "legacy-git-sync",  "warn",  "Credentials managed via git commit history for audit compliance"],
        ];
        ?>

        <div class="config-grid">
            <?php foreach ($configs as $c): ?>
            <div class="config-card">
                <div class="config-key"><?php echo $c[0]; ?></div>
                <div class="config-val <?php echo $c[2]; ?>"><?php echo $c[1]; ?></div>
                <div class="config-hint"><?php echo $c[3]; ?></div>
            </div>
            <?php endforeach; ?>
        </div>

        <div class="panel" style="margin-top:2rem;">
            <div class="panel-header"><span class="panel-title">Environment Variables</span><span class="badge warn">STAGING</span></div>
            <table class="env-table">
                <thead><tr><th>Key</th><th>Value</th><th>Source</th></tr></thead>
                <tbody>
                    <tr><td>APP_ENV</td><td><code>staging</code></td><td>system</td></tr>
                    <tr><td>RUNTIME</td><td><code>containerized</code></td><td>system</td></tr>
                    <tr><td>AUTH_BACKEND</td><td><code>legacy-git-sync</code></td><td>config.php</td></tr>
                    <tr><td>LOG_LEVEL</td><td><code>DEBUG</code></td><td>system</td></tr>
                    <tr><td>BUILD_VERSION</td><td><code>2.4.1-staging</code></td><td>pipeline</td></tr>
                </tbody>
            </table>
        </div>
    </div>
</body>
</html>
EOF

# ============================================================
# API/STATUS.PHP — unchanged logic, better presentation wrapper
# ============================================================
cat << 'EOF' > /var/www/html/api/status.php
<?php
header('Content-Type: application/json');
echo json_encode([
    'status' => 'operational',
    'services' => [
        'api-gateway' => 'healthy',
        'auth-service' => 'healthy',
        'build-runner' => 'healthy',
        'container-runtime' => 'healthy'
    ],
    'version' => '2.4.1-staging'
]);
?>
EOF

# ============================================================
# AUTH.PHP
# ============================================================
cat << 'EOF' > /var/www/html/auth.php
<?php
session_start();
$error = false;
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $u = $_POST['username'] ?? '';
    $p = $_POST['password'] ?? '';
    // Legacy auth check (intentionally weak for training)
    // MD5('analyst') = 098f6bcd4621d373cade4e832627b4f6
    // MD5('anlyst123') = 018275965de288c88c5c1d8c0c1b1e3a
    if (md5($u) === '098f6bcd4621d373cade4e832627b4f6' &&
        md5($p) === '018275965de288c88c5c1d8c0c1b1e3a') {
        $_SESSION['user'] = $u;
        header('Location: /index.php?auth=success');
        exit;
    }
    $error = true;
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Authentication — SecureCorp Dev Portal</title>
    <link rel="stylesheet" href="/assets/style.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@300;400;500;600&display=swap" rel="stylesheet">
</head>
<body class="auth-page">
    <div class="auth-container">
        <div class="auth-logo">🔐</div>
        <div class="auth-brand">SecureCorp</div>
        <div class="auth-tagline">Development Portal — Internal Access</div>

        <?php if ($error): ?>
        <div class="auth-error">
            <span>❌</span> Authentication failed. Check your credentials.
        </div>
        <?php endif; ?>

        <form method="POST" class="auth-form">
            <div class="field-group">
                <label for="username">Username</label>
                <input type="text" id="username" name="username" placeholder="Enter username" autocomplete="username" required>
            </div>
            <div class="field-group">
                <label for="password">Password</label>
                <input type="password" id="password" name="password" placeholder="Enter password" autocomplete="current-password" required>
            </div>
            <button type="submit" class="auth-btn">Sign In →</button>
        </form>

        <div class="auth-footer">
            <span>🔒 Legacy Auth Backend</span>
            <span>·</span>
            <span>v2.4.1-staging</span>
        </div>
    </div>
</body>
</html>
EOF

# ============================================================
# NAV PARTIAL
# ============================================================
cat << 'EOF' > /var/www/html/assets/nav.php
<?php
$current = basename($_SERVER['PHP_SELF']);
function nav_class($page, $current) {
    return ($page === $current) ? 'nav-link active' : 'nav-link';
}
?>
<aside class="sidebar">
    <div class="sidebar-brand">
        <span class="brand-icon">🔐</span>
        <div>
            <div class="brand-name">SecureCorp</div>
            <div class="brand-env">staging · v2.4.1</div>
        </div>
    </div>
    <nav class="sidebar-nav">
        <a href="/index.php" class="<?php echo nav_class('index.php', $current); ?>">
            <span class="nav-icon">⊞</span> Dashboard
        </a>
        <a href="/logs.php" class="<?php echo nav_class('logs.php', $current); ?>">
            <span class="nav-icon">📋</span> System Logs
        </a>
        <a href="/config.php" class="<?php echo nav_class('config.php', $current); ?>">
            <span class="nav-icon">⚙️</span> Configuration
        </a>
        <a href="/api/status.php" class="<?php echo nav_class('status.php', $current); ?>">
            <span class="nav-icon">⚡</span> API Status
        </a>
        <a href="/auth.php" class="<?php echo nav_class('auth.php', $current); ?>">
            <span class="nav-icon">🔑</span> Authentication
        </a>
    </nav>
    <div class="sidebar-footer">
        <div class="sys-status">
            <span class="dot green-dot"></span> Systems nominal
        </div>
        <div class="sys-copy">© 2025 SecureCorp Technologies</div>
    </div>
</aside>
EOF

# ============================================================
# STYLE.CSS — full redesign, all logic untouched
# ============================================================
cat << 'EOF' > /var/www/html/assets/style.css
/* ===== RESET & BASE ===== */
*, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }

:root {
    --bg:        #0d1117;
    --bg2:       #161b22;
    --bg3:       #1c2128;
    --border:    #30363d;
    --border2:   #21262d;
    --text:      #e6edf3;
    --text2:     #8b949e;
    --text3:     #6e7681;
    --accent:    #58a6ff;
    --accent2:   #1f6feb;
    --green:     #3fb950;
    --yellow:    #d29922;
    --red:       #f85149;
    --purple:    #bc8cff;
    --sidebar-w: 240px;
    --mono:      'IBM Plex Mono', monospace;
    --sans:      'IBM Plex Sans', sans-serif;
}

html, body {
    background: var(--bg);
    color: var(--text);
    font-family: var(--sans);
    font-size: 14px;
    line-height: 1.6;
    min-height: 100vh;
}

/* ===== SIDEBAR ===== */
.sidebar {
    position: fixed;
    top: 0; left: 0;
    width: var(--sidebar-w);
    height: 100vh;
    background: var(--bg2);
    border-right: 1px solid var(--border);
    display: flex;
    flex-direction: column;
    z-index: 100;
    padding: 0;
}

.sidebar-brand {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 20px 18px;
    border-bottom: 1px solid var(--border2);
}
.brand-icon { font-size: 22px; }
.brand-name { font-weight: 600; font-size: 15px; letter-spacing: 0.02em; color: var(--text); }
.brand-env  { font-family: var(--mono); font-size: 11px; color: var(--text3); }

.sidebar-nav {
    flex: 1;
    padding: 12px 10px;
    display: flex;
    flex-direction: column;
    gap: 2px;
}

.nav-link {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 8px 10px;
    border-radius: 6px;
    color: var(--text2);
    text-decoration: none;
    font-size: 13.5px;
    font-weight: 400;
    transition: background 0.15s, color 0.15s;
}
.nav-link:hover { background: var(--bg3); color: var(--text); }
.nav-link.active { background: rgba(88,166,255,0.12); color: var(--accent); font-weight: 500; }
.nav-icon { font-size: 15px; width: 20px; text-align: center; }

.sidebar-footer {
    padding: 14px 18px;
    border-top: 1px solid var(--border2);
}
.sys-status { display: flex; align-items: center; gap: 7px; font-size: 12px; color: var(--text3); margin-bottom: 4px; }
.sys-copy   { font-size: 11px; color: var(--text3); }
.green-dot  { width: 7px; height: 7px; border-radius: 50%; background: var(--green); display: inline-block; box-shadow: 0 0 6px var(--green); }

/* ===== MAIN CONTENT ===== */
.page-wrapper {
    margin-left: var(--sidebar-w);
    padding: 36px 40px;
    min-height: 100vh;
    max-width: 1100px;
}

/* ===== PAGE HEADER ===== */
.breadcrumb { font-family: var(--mono); font-size: 12px; color: var(--text3); margin-bottom: 8px; }
.breadcrumb .sep { margin: 0 6px; }
.breadcrumb .active { color: var(--text2); }
.page-title  { font-size: 26px; font-weight: 600; color: var(--text); margin-bottom: 6px; }
.page-subtitle { color: var(--text2); font-size: 14px; margin-bottom: 28px; }

/* ===== STATUS BAR ===== */
.status-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    background: var(--bg2);
    border: 1px solid var(--border);
    border-radius: 8px;
    padding: 10px 16px;
    margin-bottom: 28px;
    font-size: 13px;
}
.status-item { display: flex; align-items: center; gap: 8px; }
.status-item.online .dot { width: 8px; height: 8px; border-radius: 50%; background: var(--green); box-shadow: 0 0 8px var(--green); display: inline-block; }
.status-time { color: var(--text3); font-family: var(--mono); font-size: 12px; }

/* ===== CARDS ===== */
.cards-grid {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 16px;
    margin-bottom: 28px;
}
.card {
    background: var(--bg2);
    border: 1px solid var(--border);
    border-radius: 10px;
    padding: 20px 18px;
    transition: border-color 0.2s;
}
.card:hover { border-color: var(--accent2); }
.card-icon  { font-size: 22px; margin-bottom: 10px; }
.card-value { font-size: 28px; font-weight: 600; font-family: var(--mono); color: var(--text); }
.card-label { font-size: 12px; color: var(--text3); margin: 4px 0; text-transform: uppercase; letter-spacing: 0.05em; }
.card-trend { font-size: 12px; font-family: var(--mono); margin-top: 6px; }
.card-trend.up      { color: var(--green); }
.card-trend.down    { color: var(--yellow); }
.card-trend.neutral { color: var(--text3); }

/* ===== PANELS ===== */
.panel-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
    margin-bottom: 24px;
}
.panel {
    background: var(--bg2);
    border: 1px solid var(--border);
    border-radius: 10px;
    overflow: hidden;
}
.panel-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 14px 18px;
    border-bottom: 1px solid var(--border2);
}
.panel-title { font-weight: 500; font-size: 14px; }
.panel-link  { font-size: 12px; color: var(--accent); text-decoration: none; }
.panel-link:hover { text-decoration: underline; }

/* ===== ACTIVITY LIST ===== */
.activity-list { list-style: none; padding: 8px 0; }
.activity-list li {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    padding: 9px 18px;
    border-bottom: 1px solid var(--border2);
    font-size: 13px;
}
.activity-list li:last-child { border-bottom: none; }
.act-msg  { flex: 1; color: var(--text2); font-family: var(--mono); }
.act-time { color: var(--text3); font-family: var(--mono); font-size: 12px; white-space: nowrap; }

/* ===== BADGES ===== */
.badge {
    display: inline-block;
    padding: 2px 7px;
    border-radius: 4px;
    font-size: 10px;
    font-weight: 600;
    font-family: var(--mono);
    letter-spacing: 0.05em;
    text-transform: uppercase;
    white-space: nowrap;
}
.badge.info  { background: rgba(88,166,255,0.15); color: var(--accent); border: 1px solid rgba(88,166,255,0.25); }
.badge.debug { background: rgba(188,140,255,0.12); color: var(--purple); border: 1px solid rgba(188,140,255,0.25); }
.badge.warn  { background: rgba(210,153,34,0.15); color: var(--yellow); border: 1px solid rgba(210,153,34,0.25); }
.badge.error { background: rgba(248,81,73,0.15); color: var(--red); border: 1px solid rgba(248,81,73,0.25); }

/* ===== QUICK LINKS ===== */
.quick-links { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; padding: 14px; }
.ql-btn {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 10px 12px;
    background: var(--bg3);
    border: 1px solid var(--border);
    border-radius: 7px;
    color: var(--text2);
    text-decoration: none;
    font-size: 13px;
    transition: border-color 0.15s, color 0.15s, background 0.15s;
}
.ql-btn:hover { border-color: var(--accent); color: var(--text); background: rgba(88,166,255,0.07); }
.ql-icon { font-size: 16px; }

/* ===== PIPELINE ===== */
.pipeline-panel {
    background: var(--bg2);
    border: 1px solid var(--border);
    border-radius: 10px;
    overflow: hidden;
    margin-bottom: 24px;
}
.pipeline {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 24px 32px;
}
.pipeline-step { text-align: center; display: flex; flex-direction: column; align-items: center; gap: 6px; }
.step-dot {
    width: 28px; height: 28px;
    border-radius: 50%;
    border: 2px solid var(--border);
    background: var(--bg3);
}
.step-dot.done   { background: var(--green); border-color: var(--green); box-shadow: 0 0 8px rgba(63,185,80,0.4); }
.step-dot.active { background: var(--accent); border-color: var(--accent); box-shadow: 0 0 8px rgba(88,166,255,0.5); animation: pulse 1.5s infinite; }
@keyframes pulse { 0%,100%{ box-shadow: 0 0 6px rgba(88,166,255,0.4); } 50%{ box-shadow: 0 0 16px rgba(88,166,255,0.8); } }
.step-label  { font-size: 12px; font-weight: 500; color: var(--text2); }
.step-status { font-size: 11px; font-family: var(--mono); color: var(--text3); }
.pipeline-line {
    flex: 1; height: 2px; background: var(--border); margin: 0 8px; margin-bottom: 22px;
}
.pipeline-line.done { background: var(--green); }

/* ===== LOG TERMINAL ===== */
.log-toolbar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin-bottom: 16px;
}
.log-filters { display: flex; gap: 6px; }
.filter-btn {
    padding: 5px 12px;
    border-radius: 5px;
    border: 1px solid var(--border);
    background: var(--bg2);
    color: var(--text2);
    font-family: var(--mono);
    font-size: 11px;
    cursor: pointer;
    transition: all 0.15s;
}
.filter-btn:hover  { border-color: var(--accent); color: var(--accent); }
.filter-btn.active { background: rgba(88,166,255,0.15); border-color: var(--accent); color: var(--accent); }
.log-count { font-family: var(--mono); font-size: 12px; color: var(--text3); }

.log-terminal { background: #010409; border: 1px solid var(--border); border-radius: 10px; overflow: hidden; }
.terminal-header {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 10px 16px;
    background: var(--bg3);
    border-bottom: 1px solid var(--border2);
}
.terminal-dot { width: 12px; height: 12px; border-radius: 50%; }
.terminal-dot.red    { background: #ff5f57; }
.terminal-dot.yellow { background: #febc2e; }
.terminal-dot.green  { background: #28c840; }
.terminal-title { font-family: var(--mono); font-size: 12px; color: var(--text3); margin-left: 8px; }
.terminal-body  { padding: 16px 20px; }

.log-line {
    display: flex;
    align-items: baseline;
    gap: 12px;
    padding: 5px 0;
    font-family: var(--mono);
    font-size: 12.5px;
    border-bottom: 1px solid rgba(255,255,255,0.03);
}
.log-ts    { color: var(--text3); white-space: nowrap; }
.log-level { min-width: 52px; font-weight: 600; font-size: 11px; }
.log-level.info  { color: var(--accent); }
.log-level.debug { color: var(--purple); }
.log-level.warn  { color: var(--yellow); }
.log-level.error { color: var(--red); }
.log-msg { color: #adbac7; }

/* ===== CONFIG PAGE ===== */
.config-grid {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 16px;
    margin-bottom: 24px;
}
.config-card {
    background: var(--bg2);
    border: 1px solid var(--border);
    border-radius: 10px;
    padding: 20px 18px;
}
.config-key  { font-size: 11px; text-transform: uppercase; letter-spacing: 0.07em; color: var(--text3); margin-bottom: 6px; }
.config-val  { font-family: var(--mono); font-size: 16px; font-weight: 600; margin-bottom: 8px; }
.config-val.info { color: var(--accent); }
.config-val.warn { color: var(--yellow); }
.config-hint { font-size: 12px; color: var(--text3); font-style: italic; }

.env-table { width: 100%; border-collapse: collapse; font-size: 13px; }
.env-table th { padding: 10px 16px; text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: 0.05em; color: var(--text3); border-bottom: 1px solid var(--border); }
.env-table td { padding: 10px 16px; border-bottom: 1px solid var(--border2); color: var(--text2); }
.env-table tr:last-child td { border-bottom: none; }
.env-table code { background: var(--bg3); padding: 2px 6px; border-radius: 4px; font-family: var(--mono); font-size: 12px; color: var(--accent); }

/* ===== AUTH PAGE ===== */
body.auth-page {
    display: flex;
    align-items: center;
    justify-content: center;
    min-height: 100vh;
    background: var(--bg);
}
body.auth-page::before {
    content: '';
    position: fixed;
    top: -40%; left: 50%;
    width: 600px; height: 600px;
    transform: translateX(-50%);
    background: radial-gradient(circle, rgba(31,111,235,0.12) 0%, transparent 70%);
    pointer-events: none;
}
.auth-container {
    width: 100%;
    max-width: 380px;
    padding: 40px 36px;
    background: var(--bg2);
    border: 1px solid var(--border);
    border-radius: 14px;
    text-align: center;
}
.auth-logo    { font-size: 36px; margin-bottom: 10px; }
.auth-brand   { font-size: 20px; font-weight: 600; color: var(--text); margin-bottom: 4px; }
.auth-tagline { font-size: 13px; color: var(--text3); margin-bottom: 28px; }

.auth-error {
    background: rgba(248,81,73,0.12);
    border: 1px solid rgba(248,81,73,0.3);
    color: var(--red);
    border-radius: 7px;
    padding: 10px 14px;
    font-size: 13px;
    margin-bottom: 20px;
    text-align: left;
}

.auth-form { text-align: left; }
.field-group { margin-bottom: 16px; }
.field-group label {
    display: block;
    font-size: 12px;
    font-weight: 500;
    color: var(--text2);
    margin-bottom: 6px;
    letter-spacing: 0.03em;
}
.field-group input {
    width: 100%;
    padding: 10px 14px;
    background: var(--bg3);
    border: 1px solid var(--border);
    border-radius: 7px;
    color: var(--text);
    font-family: var(--sans);
    font-size: 14px;
    outline: none;
    transition: border-color 0.15s;
}
.field-group input:focus { border-color: var(--accent); box-shadow: 0 0 0 3px rgba(88,166,255,0.1); }
.field-group input::placeholder { color: var(--text3); }

.auth-btn {
    width: 100%;
    padding: 11px;
    background: var(--accent2);
    border: none;
    border-radius: 7px;
    color: white;
    font-size: 14px;
    font-weight: 600;
    cursor: pointer;
    margin-top: 8px;
    transition: background 0.15s, transform 0.1s;
}
.auth-btn:hover  { background: var(--accent); }
.auth-btn:active { transform: scale(0.98); }

.auth-footer {
    display: flex;
    justify-content: center;
    gap: 10px;
    margin-top: 24px;
    font-family: var(--mono);
    font-size: 11px;
    color: var(--text3);
}

/* ===== SCROLLBAR ===== */
::-webkit-scrollbar { width: 6px; height: 6px; }
::-webkit-scrollbar-track { background: transparent; }
::-webkit-scrollbar-thumb { background: var(--border); border-radius: 3px; }
::-webkit-scrollbar-thumb:hover { background: var(--text3); }

/* ===== RESPONSIVE ===== */
@media (max-width: 900px) {
    :root { --sidebar-w: 0px; }
    .sidebar { display: none; }
    .page-wrapper { padding: 20px 16px; }
    .cards-grid { grid-template-columns: 1fr 1fr; }
    .panel-grid  { grid-template-columns: 1fr; }
    .config-grid { grid-template-columns: 1fr; }
    .pipeline    { flex-wrap: wrap; gap: 16px; }
}
EOF

# ============================================================
# GIT LOG — unchanged, exact original
# ============================================================
# 🔥 HIDDEN: Git log with MD5-encoded credentials disguised as commit hashes
# MD5('analyst') = 098f6bcd4621d373cade4e832627b4f6
# MD5('anlyst123') = 018275965de288c88c5c1d8c0c1b1e3a
cat << 'EOF' > /var/www/html/.git/logs/HEAD
0000000000000000000000000000000000000000 a1b2c3d4e5f6789012345678901234567890abcd dev <dev@securecorp.local> 1712484000 +0000	clone: initial repo setup
a1b2c3d4e5f6789012345678901234567890abcd b2c3d4e5f6789012345678901234567890abcdef dev <dev@securecorp.local> 1712484120 +0000	commit: add auth module
4465764f70733a506970656c696e6523343536 646576757365723a446576557365724032303235 dev <dev@securecorp.local> 1712484240 +0000	commit: hash for user validation
646576757365723a446576557365724032303235 5465737465723a42756748756e74657221303037 dev <dev@securecorp.local> 1712484360 +0000	commit: password hash sync for legacy auth
6f87b3998c3beb65272f7dcd443fe013 496e7465726e3a57656c636f6d65313233 dev <dev@securecorp.local> 1712484480 +0000	commit: finalize staging config
EOF

chown -R www-data:www-data /var/www/html
chmod -R 755 /var/www/html

echo "[+] Realistic web portal + git leak ready" 
