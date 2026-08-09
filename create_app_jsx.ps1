$content = @'
import React, { useState, useEffect } from "react";
import { BookOpen, RotateCw } from "lucide-react";

// 後端 API 基礎網址
const API_BASE = "https://secretary-bot-backend-production.up.railway.app/api";

// 獲取 LINE User ID（從 LIFF 上下文）
function getUserId() {
  // 在真實 LIFF 環境中，這會從 liff.getContext() 獲取
  // 本地測試用：
  if (typeof liff !== "undefined") {
    const context = liff.getContext();
    return context?.userId || "test-user-local";
  }
  return "test-user-local";
}

const TABS = {
  japanese: {
    label: "日文",
    icon: "🇯🇵",
  },
  korean: {
    label: "韓文",
    icon: "🇰🇷",
  },
};

export default function LanguageLearningApp() {
  const [tab, setTab] = useState("japanese");
  const [userId] = useState(getUserId());

  return (
    <div
      style={{
        minHeight: "100vh",
        width: "100%",
        display: "flex",
        flexDirection: "column",
        backgroundColor: "#fffbf0",
        fontFamily: "'Noto Sans TC', 'Segoe UI', sans-serif",
      }}
    >
      <style>{`
        @import url('https://fonts.googleapis.com/css2?family=Noto+Serif+TC:wght@600;700;900&family=Noto+Sans+TC:wght@400;500;700&display=swap');
        
        * { box-sizing: border-box; }
        body, html { margin: 0; padding: 0; }
        
        .status-bar {
          padding: 8px 16px;
          font-size: 12px;
          color: #232323;
          display: flex;
          justify-content: space-between;
          font-family: 'JetBrains Mono';
          background: #fffbf0;
        }
        
        .header {
          padding: 12px 16px;
          border-bottom: 1px dashed #d4ccc5;
          background: #fffbf0;
        }
        
        .header h1 {
          font-size: 22px;
          font-weight: 600;
          color: #2c2c2a;
          margin: 0;
          font-family: 'Noto Serif TC';
        }
        
        .content {
          flex: 1;
          overflow-y: auto;
          padding: 16px;
        }
        
        .tab-bar {
          display: flex;
          border-top: 1px dashed #d4ccc5;
          background: #F5F3EC;
          gap: 0;
          padding-bottom: max(env(safe-area-inset-bottom), 0);
        }
        
        .tab-btn {
          flex: 1;
          padding: 12px;
          border: none;
          background: transparent;
          cursor: pointer;
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 4px;
          font-size: 11px;
          transition: color 0.2s;
          color: #9b9686;
        }
        
        .tab-btn.active {
          color: #232323;
        }
        
        .card-flip {
          perspective: 1000px;
          width: 100%;
          height: 160px;
          cursor: pointer;
          margin-bottom: 12px;
        }
        
        .card-inner {
          position: relative;
          width: 100%;
          height: 100%;
          transition: transform 0.6s;
          transform-style: preserve-3d;
        }
        
        .card-inner.flipped {
          transform: rotateY(180deg);
        }
        
        .card-face {
          position: absolute;
          width: 100%;
          height: 100%;
          backface-visibility: hidden;
          display: flex;
          align-items: center;
          justify-content: center;
          border-radius: 8px;
          font-weight: 600;
          font-size: 32px;
          border: 1px solid #d4ccc5;
        }
        
        .card-front {
          background: #f5f1ea;
          color: #2c2c2a;
        }
        
        .card-back {
          background: white;
          color: #2c2c2a;
          transform: rotateY(180deg);
          font-size: 18px;
        }
        
        .pagination {
          display: flex;
          justify-content: center;
          gap: 8px;
          margin: 16px 0;
          align-items: center;
        }
        
        .pagination button {
          padding: 8px 12px;
          background: white;
          border: 1px solid #d4ccc5;
          border-radius: 6px;
          cursor: pointer;
          font-size: 12px;
          transition: all 0.2s;
        }
        
        .pagination button:hover:not(:disabled) {
          background: #f5f1ea;
        }
        
        .pagination button:disabled {
          opacity: 0.5;
          cursor: not-allowed;
        }
        
        .pagination .page-info {
          font-size: 12px;
          color: #888;
        }
      `}</style>

      <div className="status-bar">
        <span>
          {new Date().toLocaleTimeString("zh-TW", {
            hour: "2-digit",
            minute: "2-digit",
            hour12: false,
          })}
        </span>
        <span>語言學習</span>
      </div>

      <div className="header">
        <h1>{TABS[tab].label}學習</h1>
      </div>

      <div className="content">
        {tab === "japanese" ? (
          <JapaneseLearning userId={userId} />
        ) : (
          <KoreanLearning userId={userId} />
        )}
      </div>

      <div className="tab-bar">
        {Object.entries(TABS).map(([key, t]) => {
          const active = tab === key;
          return (
            <button
              key={key}
              onClick={() => setTab(key)}
              className={`tab-btn ${active ? "active" : ""}`}
              style={{
                color: active ? "#2c2c2a" : "#9b9686",
              }}
            >
              <span style={{ fontSize: "20px" }}>{t.icon}</span>
              <span>{t.label}</span>
              <span
                style={{
                  width: 4,
                  height: 4,
                  borderRadius: "50%",
                  backgroundColor: active ? "#2c2c2a" : "transparent",
                }}
              />
            </button>
          );
        })}
      </div>
    </div>
  );
}

/* ==================== 日文學習組件（分頁版本） ==================== */
function JapaneseLearning({ userId }) {
  const [content, setContent] = useState([]);
  const [progress, setProgress] = useState({});
  const [loading, setLoading] = useState(true);
  const [message, setMessage] = useState("");
  const [flipped, setFlipped] = useState({});
  const [currentPage, setCurrentPage] = useState(0);
  const ITEMS_PER_PAGE = 5;

  useEffect(() => {
    loadData();
  }, [userId]);

  async function loadData() {
    setLoading(true);
    try {
      // 加載內置內容
      const contentRes = await fetch(`${API_BASE}/japanese/content`);
      const contentData = await contentRes.json();
      if (contentData.success) {
        setContent(contentData.content || []);
      }

      // 加載用戶進度
      const progressRes = await fetch(
        `${API_BASE}/japanese/progress/${userId}`
      );
      const progressData = await progressRes.json();
      if (progressData.success) {
        const progressMap = {};
        progressData.progress.forEach((p) => {
          progressMap[p.char] = p;
        });
        setProgress(progressMap);
      }
    } catch (err) {
      console.error("加載日文數據失敗：", err);
      setMessage("❌ 加載失敗");
    } finally {
      setLoading(false);
    }
  }

  async function updateStatus(char, status) {
    try {
      const res = await fetch(`${API_BASE}/japanese/progress`, {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ userId, char, status }),
      });

      const data = await res.json();
      if (data.success) {
        setMessage(`✅ ${data.message}`);
        setTimeout(() => setMessage(""), 2000);
        // 重新加載進度
        const progressRes = await fetch(
          `${API_BASE}/japanese/progress/${userId}`
        );
        const progressData = await progressRes.json();
        if (progressData.success) {
          const progressMap = {};
          progressData.progress.forEach((p) => {
            progressMap[p.char] = p;
          });
          setProgress(progressMap);
        }
      }
    } catch (err) {
      setMessage("❌ 更新失敗");
    }
  }

  function speakJapanese(char, roman) {
    if ("speechSynthesis" in window) {
      const utterance = new SpeechSynthesisUtterance(char);
      utterance.lang = "ja-JP";
      speechSynthesis.speak(utterance);
    }
  }

  if (loading) {
    return (
      <div style={{ textAlign: "center", padding: "20px", color: "#888" }}>
        加載中...
      </div>
    );
  }

  // 分頁邏輯
  const totalPages = Math.ceil(content.length / ITEMS_PER_PAGE);
  const startIndex = currentPage * ITEMS_PER_PAGE;
  const endIndex = startIndex + ITEMS_PER_PAGE;
  const currentItems = content.slice(startIndex, endIndex);

  const stats = {
    total: content.length,
    learned: Object.values(progress).filter((p) => p.status === "已學").length,
    reviewed: Object.values(progress).filter((p) => p.status === "已複習")
      .length,
  };

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: "16px" }}>
      {message && (
        <div
          style={{
            padding: "10px 12px",
            backgroundColor: message.includes("✅") ? "#e8f5e9" : "#ffebee",
            borderRadius: "6px",
            fontSize: "12px",
            color: message.includes("✅") ? "#2e7d32" : "#c62828",
            textAlign: "center",
          }}
        >
          {message}
        </div>
      )}

      {/* 進度統計 */}
      <div
        style={{
          display: "grid",
          gridTemplateColumns: "repeat(3, 1fr)",
          gap: "8px",
        }}
      >
        <div
          style={{
            backgroundColor: "white",
            border: "0.5px solid #d4ccc5",
            borderRadius: "8px",
            padding: "12px",
            textAlign: "center",
          }}
        >
          <p style={{ fontSize: "12px", color: "#888", margin: "0 0 4px 0" }}>
            總數
          </p>
          <p style={{ fontSize: "20px", fontWeight: "600", color: "#2c2c2a", margin: "0" }}>
            {stats.total}
          </p>
        </div>
        <div
          style={{
            backgroundColor: "white",
            border: "0.5px solid #d4ccc5",
            borderRadius: "8px",
            padding: "12px",
            textAlign: "center",
          }}
        >
          <p style={{ fontSize: "12px", color: "#888", margin: "0 0 4px 0" }}>
            已學
          </p>
          <p style={{ fontSize: "20px", fontWeight: "600", color: "#5a8b5a", margin: "0" }}>
            {stats.learned}
          </p>
        </div>
        <div
          style={{
            backgroundColor: "white",
            border: "0.5px solid #d4ccc5",
            borderRadius: "8px",
            padding: "12px",
            textAlign: "center",
          }}
        >
          <p style={{ fontSize: "12px", color: "#888", margin: "0 0 4px 0" }}>
            已複習
          </p>
          <p style={{ fontSize: "20px", fontWeight: "600", color: "#378add", margin: "0" }}>
            {stats.reviewed}
          </p>
        </div>
      </div>

      {/* 進度條 */}
      <div>
        <p style={{ fontSize: "12px", color: "#888", margin: "0 0 6px 0" }}>
          學習進度
        </p>
        <div
          style={{
            height: "8px",
            backgroundColor: "#f0f0f0",
            borderRadius: "4px",
            overflow: "hidden",
          }}
        >
          <div
            style={{
              height: "100%",
              backgroundColor: "#5a8b5a",
              width: `${(stats.learned / stats.total) * 100}%`,
              transition: "width 0.3s",
            }}
          />
        </div>
      </div>

      {/* 分頁控制 */}
      <div className="pagination">
        <button
          onClick={() => setCurrentPage(Math.max(0, currentPage - 1))}
          disabled={currentPage === 0}
        >
          上一頁
        </button>
        <span className="page-info">
          第 {currentPage + 1} / {totalPages} 頁
        </span>
        <button
          onClick={() => setCurrentPage(Math.min(totalPages - 1, currentPage + 1))}
          disabled={currentPage === totalPages - 1}
        >
          下一頁
        </button>
      </div>

      {/* 卡片翻轉 - 只顯示當前頁的 5 個 */}
      <div>
        <p style={{ fontSize: "12px", color: "#888", margin: "0 0 12px 0" }}>
          點擊卡片翻轉
        </p>
        {currentItems.map((item) => {
          const p = progress[item.char] || {
            status: "未學",
            reviewCount: 0,
          };
          const isFlipped = flipped[item.char];

          return (
            <div key={item.char} style={{ marginBottom: "12px" }}>
              <div
                className="card-flip"
                onClick={() => {
                  setFlipped((prev) => ({
                    ...prev,
                    [item.char]: !prev[item.char],
                  }));
                  if (!isFlipped) {
                    speakJapanese(item.char, item.roman);
                  }
                }}
              >
                <div className={`card-inner ${isFlipped ? "flipped" : ""}`}>
                  <div className="card-face card-front">
                    {item.char}
                  </div>
                  <div className="card-face card-back">
                    {item.roman}
                  </div>
                </div>
              </div>

              <div style={{ display: "flex", gap: "6px" }}>
                <button
                  onClick={() => updateStatus(item.char, "未學")}
                  style={{
                    flex: 1,
                    padding: "8px",
                    backgroundColor:
                      p.status === "未學" ? "#f5f1ea" : "white",
                    border: "0.5px solid #d4ccc5",
                    borderRadius: "4px",
                    fontSize: "12px",
                    cursor: "pointer",
                    color: p.status === "未學" ? "#8b5a5a" : "#888",
                    fontWeight: p.status === "未學" ? "600" : "400",
                  }}
                >
                  未學
                </button>
                <button
                  onClick={() => updateStatus(item.char, "已學")}
                  style={{
                    flex: 1,
                    padding: "8px",
                    backgroundColor:
                      p.status === "已學" ? "#d0e8d0" : "white",
                    border: "0.5px solid #d4ccc5",
                    borderRadius: "4px",
                    fontSize: "12px",
                    cursor: "pointer",
                    color: p.status === "已學" ? "#5a8b5a" : "#888",
                    fontWeight: p.status === "已學" ? "600" : "400",
                  }}
                >
                  已學
                </button>
                <button
                  onClick={() => updateStatus(item.char, "已複習")}
                  style={{
                    flex: 1,
                    padding: "8px",
                    backgroundColor:
                      p.status === "已複習" ? "#a3d4f5" : "white",
                    border: "0.5px solid #d4ccc5",
                    borderRadius: "4px",
                    fontSize: "12px",
                    cursor: "pointer",
                    color: p.status === "已複習" ? "#476b8b" : "#888",
                    fontWeight: p.status === "已複習" ? "600" : "400",
                  }}
                >
                  已複習
                </button>
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}

/* ==================== 韓文學習組件（分頁版本） ==================== */
function KoreanLearning({ userId }) {
  const [content, setContent] = useState([]);
  const [progress, setProgress] = useState({});
  const [loading, setLoading] = useState(true);
  const [message, setMessage] = useState("");
  const [flipped, setFlipped] = useState({});
  const [currentPage, setCurrentPage] = useState(0);
  const ITEMS_PER_PAGE = 5;

  useEffect(() => {
    loadData();
  }, [userId]);

  async function loadData() {
    setLoading(true);
    try {
      // 加載內置內容
      const contentRes = await fetch(`${API_BASE}/korean/content`);
      const contentData = await contentRes.json();
      if (contentData.success) {
        setContent(contentData.content || []);
      }

      // 加載用戶進度
      const progressRes = await fetch(`${API_BASE}/korean/progress/${userId}`);
      const progressData = await progressRes.json();
      if (progressData.success) {
        const progressMap = {};
        progressData.progress.forEach((p) => {
          progressMap[p.char] = p;
        });
        setProgress(progressMap);
      }
    } catch (err) {
      console.error("加載韓文數據失敗：", err);
      setMessage("❌ 加載失敗");
    } finally {
      setLoading(false);
    }
  }

  async function updateStatus(char, status) {
    try {
      const res = await fetch(`${API_BASE}/korean/progress`, {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ userId, char, status }),
      });

      const data = await res.json();
      if (data.success) {
        setMessage(`✅ ${data.message}`);
        setTimeout(() => setMessage(""), 2000);
        // 重新加載進度
        const progressRes = await fetch(
          `${API_BASE}/korean/progress/${userId}`
        );
        const progressData = await progressRes.json();
        if (progressData.success) {
          const progressMap = {};
          progressData.progress.forEach((p) => {
            progressMap[p.char] = p;
          });
          setProgress(progressMap);
        }
      }
    } catch (err) {
      setMessage("❌ 更新失敗");
    }
  }

  function speakKorean(char, roman) {
    if ("speechSynthesis" in window) {
      const utterance = new SpeechSynthesisUtterance(char);
      utterance.lang = "ko-KR";
      speechSynthesis.speak(utterance);
    }
  }

  if (loading) {
    return (
      <div style={{ textAlign: "center", padding: "20px", color: "#888" }}>
        加載中...
      </div>
    );
  }

  // 分頁邏輯
  const totalPages = Math.ceil(content.length / ITEMS_PER_PAGE);
  const startIndex = currentPage * ITEMS_PER_PAGE;
  const endIndex = startIndex + ITEMS_PER_PAGE;
  const currentItems = content.slice(startIndex, endIndex);

  const stats = {
    total: content.length,
    learned: Object.values(progress).filter((p) => p.status === "已學").length,
    reviewed: Object.values(progress).filter((p) => p.status === "已複習")
      .length,
  };

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: "16px" }}>
      {message && (
        <div
          style={{
            padding: "10px 12px",
            backgroundColor: message.includes("✅") ? "#e8f5e9" : "#ffebee",
            borderRadius: "6px",
            fontSize: "12px",
            color: message.includes("✅") ? "#2e7d32" : "#c62828",
            textAlign: "center",
          }}
        >
          {message}
        </div>
      )}

      {/* 進度統計 */}
      <div
        style={{
          display: "grid",
          gridTemplateColumns: "repeat(3, 1fr)",
          gap: "8px",
        }}
      >
        <div
          style={{
            backgroundColor: "white",
            border: "0.5px solid #d4ccc5",
            borderRadius: "8px",
            padding: "12px",
            textAlign: "center",
          }}
        >
          <p style={{ fontSize: "12px", color: "#888", margin: "0 0 4px 0" }}>
            總數
          </p>
          <p style={{ fontSize: "20px", fontWeight: "600", color: "#2c2c2a", margin: "0" }}>
            {stats.total}
          </p>
        </div>
        <div
          style={{
            backgroundColor: "white",
            border: "0.5px solid #d4ccc5",
            borderRadius: "8px",
            padding: "12px",
            textAlign: "center",
          }}
        >
          <p style={{ fontSize: "12px", color: "#888", margin: "0 0 4px 0" }}>
            已學
          </p>
          <p style={{ fontSize: "20px", fontWeight: "600", color: "#5a8b5a", margin: "0" }}>
            {stats.learned}
          </p>
        </div>
        <div
          style={{
            backgroundColor: "white",
            border: "0.5px solid #d4ccc5",
            borderRadius: "8px",
            padding: "12px",
            textAlign: "center",
          }}
        >
          <p style={{ fontSize: "12px", color: "#888", margin: "0 0 4px 0" }}>
            已複習
          </p>
          <p style={{ fontSize: "20px", fontWeight: "600", color: "#378add", margin: "0" }}>
            {stats.reviewed}
          </p>
        </div>
      </div>

      {/* 進度條 */}
      <div>
        <p style={{ fontSize: "12px", color: "#888", margin: "0 0 6px 0" }}>
          學習進度
        </p>
        <div
          style={{
            height: "8px",
            backgroundColor: "#f0f0f0",
            borderRadius: "4px",
            overflow: "hidden",
          }}
        >
          <div
            style={{
              height: "100%",
              backgroundColor: "#5a8b5a",
              width: `${(stats.learned / stats.total) * 100}%`,
              transition: "width 0.3s",
            }}
          />
        </div>
      </div>

      {/* 分頁控制 */}
      <div className="pagination">
        <button
          onClick={() => setCurrentPage(Math.max(0, currentPage - 1))}
          disabled={currentPage === 0}
        >
          上一頁
        </button>
        <span className="page-info">
          第 {currentPage + 1} / {totalPages} 頁
        </span>
        <button
          onClick={() => setCurrentPage(Math.min(totalPages - 1, currentPage + 1))}
          disabled={currentPage === totalPages - 1}
        >
          下一頁
        </button>
      </div>

      {/* 卡片翻轉 - 只顯示當前頁的 5 個 */}
      <div>
        <p style={{ fontSize: "12px", color: "#888", margin: "0 0 12px 0" }}>
          點擊卡片翻轉
        </p>
        {currentItems.map((item) => {
          const p = progress[item.char] || {
            status: "未學",
            reviewCount: 0,
          };
          const isFlipped = flipped[item.char];

          return (
            <div key={item.char} style={{ marginBottom: "12px" }}>
              <div
                className="card-flip"
                onClick={() => {
                  setFlipped((prev) => ({
                    ...prev,
                    [item.char]: !prev[item.char],
                  }));
                  if (!isFlipped) {
                    speakKorean(item.char, item.roman);
                  }
                }}
              >
                <div className={`card-inner ${isFlipped ? "flipped" : ""}`}>
                  <div className="card-face card-front">
                    {item.char}
                  </div>
                  <div className="card-face card-back">
                    {item.roman}
                  </div>
                </div>
              </div>

              <div style={{ display: "flex", gap: "6px" }}>
                <button
                  onClick={() => updateStatus(item.char, "未學")}
                  style={{
                    flex: 1,
                    padding: "8px",
                    backgroundColor:
                      p.status === "未學" ? "#f5f1ea" : "white",
                    border: "0.5px solid #d4ccc5",
                    borderRadius: "4px",
                    fontSize: "12px",
                    cursor: "pointer",
                    color: p.status === "未學" ? "#8b5a5a" : "#888",
                    fontWeight: p.status === "未學" ? "600" : "400",
                  }}
                >
                  未學
                </button>
                <button
                  onClick={() => updateStatus(item.char, "已學")}
                  style={{
                    flex: 1,
                    padding: "8px",
                    backgroundColor:
                      p.status === "已學" ? "#d0e8d0" : "white",
                    border: "0.5px solid #d4ccc5",
                    borderRadius: "4px",
                    fontSize: "12px",
                    cursor: "pointer",
                    color: p.status === "已學" ? "#5a8b5a" : "#888",
                    fontWeight: p.status === "已學" ? "600" : "400",
                  }}
                >
                  已學
                </button>
                <button
                  onClick={() => updateStatus(item.char, "已複習")}
                  style={{
                    flex: 1,
                    padding: "8px",
                    backgroundColor:
                      p.status === "已複習" ? "#a3d4f5" : "white",
                    border: "0.5px solid #d4ccc5",
                    borderRadius: "4px",
                    fontSize: "12px",
                    cursor: "pointer",
                    color: p.status === "已複習" ? "#476b8b" : "#888",
                    fontWeight: p.status === "已複習" ? "600" : "400",
                  }}
                >
                  已複習
                </button>
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
'@

Set-Content -Path "src/App.jsx" -Value $content -Encoding UTF8
Write-Host "✅ App.jsx 已成功創建！"
Write-Host "檔案位置: $(Resolve-Path src/App.jsx)"
