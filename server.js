require('dotenv').config();
const express = require('express');
const cors = require('cors');
const { Client } = require('@notionhq/client');

const app = express();

// 中間件設定
app.use(express.json());
app.use(cors());

// Notion 客戶端初始化
const notion = new Client({
  auth: process.env.NOTION_API_TOKEN,
});

// 從環境變數讀取 Database IDs - 秘書 Bot
const EXPENSE_DB_ID = process.env.EXPENSE_DB_ID;
const SCHEDULE_DB_ID = process.env.SCHEDULE_DB_ID;
const IDEA_DB_ID = process.env.IDEA_DB_ID;

// 從環境變數讀取 Database IDs - 語言學習 Bot
const JAPANESE_DB_ID = process.env.JAPANESE_DB_ID;
const USER_JAPANESE_DB_ID = process.env.USER_JAPANESE_DB_ID;
const KOREAN_DB_ID = process.env.KOREAN_DB_ID;
const USER_KOREAN_DB_ID = process.env.USER_KOREAN_DB_ID;

// 健康檢查端點（用來驗證伺服器是否正常運作）
app.get('/health', (req, res) => {
  res.json({ status: 'Server is running ✅' });
});

// ============ 記帳相關 API ============

app.post('/api/expense', async (req, res) => {
  try {
    const { amount, note, category, date, paymentMethod } = req.body;

    if (!amount || !note || !category || !date) {
      return res.status(400).json({
        error: '缺少必填欄位：amount, note, category, date',
      });
    }

    const response = await notion.pages.create({
      parent: { database_id: EXPENSE_DB_ID },
      properties: {
        Title: {
          title: [{ text: { content: note } }],
        },
        日期: {
          date: { start: date },
        },
        金額: {
          number: parseFloat(amount),
        },
        分類: {
          select: { name: category },
        },
        ...(paymentMethod && {
          付款方式: {
            select: { name: paymentMethod },
          },
        }),
      },
    });

    res.json({
      success: true,
      message: `✅ 已記錄：${note} NT$${amount}`,
      pageId: response.id,
    });
  } catch (error) {
    console.error('記帳 API 錯誤：', error.message);
    res.status(500).json({
      error: '記帳失敗',
      details: error.message,
    });
  }
});

app.get('/api/expenses', async (req, res) => {
  try {
    const now = new Date();
    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1)
      .toISOString()
      .split('T')[0];
    const monthEnd = new Date(now.getFullYear(), now.getMonth() + 1, 0)
      .toISOString()
      .split('T')[0];

    const response = await notion.databases.query({
      database_id: EXPENSE_DB_ID,
      filter: {
        property: '日期',
        date: {
          on_or_after: monthStart,
          on_or_before: monthEnd,
        },
      },
    });

    const expenses = response.results.map((page) => ({
      id: page.id,
      note: page.properties.Title.title[0]?.text.content || '',
      amount: page.properties.金額.number || 0,
      date: page.properties.日期.date.start,
      category: page.properties.分類.select?.name || '',
    }));

    res.json({
      success: true,
      total: expenses.reduce((sum, e) => sum + e.amount, 0),
      count: expenses.length,
      expenses,
    });
  } catch (error) {
    console.error('取得支出列表錯誤：', error.message);
    res.status(500).json({
      error: '取得支出列表失敗',
      details: error.message,
    });
  }
});

// ============ 行程相關 API ============

app.post('/api/schedule', async (req, res) => {
  try {
    const { title, date, time, place, category, priority } = req.body;

    if (!title || !date || !time) {
      return res.status(400).json({
        error: '缺少必填欄位：title, date, time',
      });
    }

    const startTime = `${date}T${time}:00+08:00`;

    const response = await notion.pages.create({
      parent: { database_id: SCHEDULE_DB_ID },
      properties: {
        Title: {
          title: [{ text: { content: title } }],
        },
        開始時間: {
          date: { start: startTime },
        },
        ...(place && {
          地點: {
            rich_text: [{ text: { content: place } }],
          },
        }),
        ...(category && {
          分類: {
            select: { name: category },
          },
        }),
        ...(priority && {
          優先度: {
            select: { name: priority },
          },
        }),
      },
    });

    res.json({
      success: true,
      message: `✅ 已新增行程：${title}`,
      pageId: response.id,
    });
  } catch (error) {
    console.error('行程 API 錯誤：', error.message);
    res.status(500).json({
      error: '新增行程失敗',
      details: error.message,
    });
  }
});

app.get('/api/schedules', async (req, res) => {
  try {
    const today = new Date().toISOString().split('T')[0];

    const response = await notion.databases.query({
      database_id: SCHEDULE_DB_ID,
      filter: {
        property: '開始時間',
        date: {
          on_or_after: today,
        },
      },
      sorts: [
        {
          property: '開始時間',
          direction: 'ascending',
        },
      ],
    });

    const schedules = response.results.map((page) => ({
      id: page.id,
      title: page.properties.Title.title[0]?.text.content || '',
      startTime: page.properties.開始時間.date?.start || '',
      place: page.properties.地點?.rich_text[0]?.text.content || '',
      category: page.properties.分類?.select?.name || '',
      priority: page.properties.優先度?.select?.name || '',
    }));

    res.json({
      success: true,
      count: schedules.length,
      schedules,
    });
  } catch (error) {
    console.error('取得行程列表錯誤：', error.message);
    res.status(500).json({
      error: '取得行程列表失敗',
      details: error.message,
    });
  }
});

// ============ 靈感相關 API ============

app.post('/api/idea', async (req, res) => {
  try {
    const { text, tag, date, source } = req.body;

    if (!text || !date) {
      return res.status(400).json({
        error: '缺少必填欄位：text, date',
      });
    }

    const response = await notion.pages.create({
      parent: { database_id: IDEA_DB_ID },
      properties: {
        Title: {
          title: [{ text: { content: text.substring(0, 100) } }],
        },
        內容: {
          rich_text: [{ text: { content: text } }],
        },
        記錄日期: {
          date: { start: date },
        },
        ...(tag && {
          標籤: {
            multi_select: [{ name: tag }],
          },
        }),
        ...(source && {
          來源: {
            select: { name: source },
          },
        }),
      },
    });

    res.json({
      success: true,
      message: `✅ 已記錄靈感`,
      pageId: response.id,
    });
  } catch (error) {
    console.error('靈感 API 錯誤：', error.message);
    res.status(500).json({
      error: '記錄靈感失敗',
      details: error.message,
    });
  }
});

app.get('/api/ideas', async (req, res) => {
  try {
    const response = await notion.databases.query({
      database_id: IDEA_DB_ID,
      sorts: [
        {
          property: '記錄日期',
          direction: 'descending',
        },
      ],
    });

    const ideas = response.results.map((page) => ({
      id: page.id,
      title: page.properties.Title.title[0]?.text.content || '',
      content: page.properties.內容.rich_text[0]?.text.content || '',
      date: page.properties.記錄日期.date?.start || '',
      tags: page.properties.標籤.multi_select?.map((t) => t.name) || [],
      source: page.properties.來源?.select?.name || '',
    }));

    res.json({
      success: true,
      count: ideas.length,
      ideas,
    });
  } catch (error) {
    console.error('取得靈感列表錯誤：', error.message);
    res.status(500).json({
      error: '取得靈感列表失敗',
      details: error.message,
    });
  }
});

// ============ 日文 API ============

app.get("/api/japanese/content", async (req, res) => {
  try {
    if (!JAPANESE_DB_ID) {
      return res.status(500).json({ success: false, error: "JAPANESE_DB_ID 環境變數未設置" });
    }

    const response = await notion.databases.query({
      database_id: JAPANESE_DB_ID,
    });

    const content = response.results.map((page) => ({
      id: page.id,
      char: page.properties.Title?.title[0]?.plain_text || "",
      roman: page.properties["罗马字"]?.rich_text[0]?.plain_text || "",
      row: page.properties["行"]?.rich_text[0]?.plain_text || "",
    }));

    res.json({ success: true, content });
  } catch (error) {
    console.error("日文內容獲取失敗：", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get("/api/japanese/progress/:userId", async (req, res) => {
  const { userId } = req.params;

  try {
    if (!USER_JAPANESE_DB_ID) {
      return res.status(500).json({ success: false, error: "USER_JAPANESE_DB_ID 環境變數未設置" });
    }

    const response = await notion.databases.query({
      database_id: USER_JAPANESE_DB_ID,
      filter: {
        property: "User_ID",
        rich_text: {
          equals: userId,
        },
      },
    });

    const progress = response.results.map((page) => ({
      id: page.id,
      userId: page.properties.User_ID?.rich_text[0]?.plain_text || "",
      char: page.properties["音標"]?.rich_text[0]?.plain_text || "",
      status: page.properties["學習狀態"]?.select?.name || "未學",
      reviewCount: page.properties["複習次數"]?.number || 0,
      lastReview: page.properties["最後複習"]?.date?.start || null,
    }));

    res.json({ success: true, progress });
  } catch (error) {
    console.error("日文進度獲取失敗：", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

app.put("/api/japanese/progress", async (req, res) => {
  const { userId, char, status } = req.body;

  if (!userId || !char || !status) {
    return res.status(400).json({ success: false, error: "缺少必要參數" });
  }

  try {
    if (!USER_JAPANESE_DB_ID) {
      return res.status(500).json({ success: false, error: "USER_JAPANESE_DB_ID 環境變數未設置" });
    }

    const existing = await notion.databases.query({
      database_id: USER_JAPANESE_DB_ID,
      filter: {
        and: [
          {
            property: "User_ID",
            rich_text: {
              equals: userId,
            },
          },
          {
            property: "音標",
            rich_text: {
              equals: char,
            },
          },
        ],
      },
    });

    if (existing.results.length > 0) {
      const pageId = existing.results[0].id;
      const reviewCount = existing.results[0].properties["複習次數"]?.number || 0;

      await notion.pages.update({
        page_id: pageId,
        properties: {
          "學習狀態": {
            select: {
              name: status,
            },
          },
          "複習次數": {
            number: reviewCount + 1,
          },
          "最後複習": {
            date: {
              start: new Date().toISOString().split("T")[0],
            },
          },
        },
      });

      res.json({
        success: true,
        message: `日文「${char}」已更新為「${status}」`,
      });
    } else {
      await notion.pages.create({
        parent: {
          database_id: USER_JAPANESE_DB_ID,
        },
        properties: {
          User_ID: {
            rich_text: [
              {
                text: {
                  content: userId,
                },
              },
            ],
          },
          "音標": {
            rich_text: [
              {
                text: {
                  content: char,
                },
              },
            ],
          },
          "學習狀態": {
            select: {
              name: status,
            },
          },
          "複習次數": {
            number: 1,
          },
          "最後複習": {
            date: {
              start: new Date().toISOString().split("T")[0],
            },
          },
        },
      });

      res.json({
        success: true,
        message: `日文「${char}」已記錄為「${status}」`,
      });
    }
  } catch (error) {
    console.error("日文進度更新失敗：", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

// ============ 韓文 API ============

app.get("/api/korean/content", async (req, res) => {
  try {
    if (!KOREAN_DB_ID) {
      return res.status(500).json({ success: false, error: "KOREAN_DB_ID 環境變數未設置" });
    }

    const response = await notion.databases.query({
      database_id: KOREAN_DB_ID,
    });

    const content = response.results.map((page) => ({
      id: page.id,
      char: page.properties.Title?.title[0]?.plain_text || "",
      roman: page.properties["罗马字"]?.rich_text[0]?.plain_text || "",
      row: page.properties["行"]?.rich_text[0]?.plain_text || "",
    }));

    res.json({ success: true, content });
  } catch (error) {
    console.error("韓文內容獲取失敗：", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get("/api/korean/progress/:userId", async (req, res) => {
  const { userId } = req.params;

  try {
    if (!USER_KOREAN_DB_ID) {
      return res.status(500).json({ success: false, error: "USER_KOREAN_DB_ID 環境變數未設置" });
    }

    const response = await notion.databases.query({
      database_id: USER_KOREAN_DB_ID,
      filter: {
        property: "User_ID",
        rich_text: {
          equals: userId,
        },
      },
    });

    const progress = response.results.map((page) => ({
      id: page.id,
      userId: page.properties.User_ID?.rich_text[0]?.plain_text || "",
      char: page.properties["音標"]?.rich_text[0]?.plain_text || "",
      status: page.properties["學習狀態"]?.select?.name || "未學",
      reviewCount: page.properties["複習次數"]?.number || 0,
      lastReview: page.properties["最後複習"]?.date?.start || null,
    }));

    res.json({ success: true, progress });
  } catch (error) {
    console.error("韓文進度獲取失敗：", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

app.put("/api/korean/progress", async (req, res) => {
  const { userId, char, status } = req.body;

  if (!userId || !char || !status) {
    return res.status(400).json({ success: false, error: "缺少必要參數" });
  }

  try {
    if (!USER_KOREAN_DB_ID) {
      return res.status(500).json({ success: false, error: "USER_KOREAN_DB_ID 環境變數未設置" });
    }

    const existing = await notion.databases.query({
      database_id: USER_KOREAN_DB_ID,
      filter: {
        and: [
          {
            property: "User_ID",
            rich_text: {
              equals: userId,
            },
          },
          {
            property: "音標",
            rich_text: {
              equals: char,
            },
          },
        ],
      },
    });

    if (existing.results.length > 0) {
      const pageId = existing.results[0].id;
      const reviewCount = existing.results[0].properties["複習次數"]?.number || 0;

      await notion.pages.update({
        page_id: pageId,
        properties: {
          "學習狀態": {
            select: {
              name: status,
            },
          },
          "複習次數": {
            number: reviewCount + 1,
          },
          "最後複習": {
            date: {
              start: new Date().toISOString().split("T")[0],
            },
          },
        },
      });

      res.json({
        success: true,
        message: `韓文「${char}」已更新為「${status}」`,
      });
    } else {
      await notion.pages.create({
        parent: {
          database_id: USER_KOREAN_DB_ID,
        },
        properties: {
          User_ID: {
            rich_text: [
              {
                text: {
                  content: userId,
                },
              },
            ],
          },
          "音標": {
            rich_text: [
              {
                text: {
                  content: char,
                },
              },
            ],
          },
          "學習狀態": {
            select: {
              name: status,
            },
          },
          "複習次數": {
            number: 1,
          },
          "最後複習": {
            date: {
              start: new Date().toISOString().split("T")[0],
            },
          },
        },
      });

      res.json({
        success: true,
        message: `韓文「${char}」已記錄為「${status}」`,
      });
    }
  } catch (error) {
    console.error("韓文進度更新失敗：", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

// ============ 錯誤處理 ============

app.use((err, req, res, next) => {
  console.error('伺服器錯誤：', err);
  res.status(500).json({
    error: '伺服器內部錯誤',
    message: err.message,
  });
});

// ============ 啟動伺服器 ============

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`🚀 個人秘書 + 語言學習 Bot 後端伺服器已啟動`);
  console.log(`📍 監聽埠口：${PORT}`);
  console.log(`✅ 健康檢查：http://localhost:${PORT}/health`);
  console.log(`\n【秘書 Bot 環境變數檢查】`);
  console.log(`  NOTION_API_TOKEN: ${process.env.NOTION_API_TOKEN ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`  EXPENSE_DB_ID: ${process.env.EXPENSE_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`  SCHEDULE_DB_ID: ${process.env.SCHEDULE_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`  IDEA_DB_ID: ${process.env.IDEA_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`\n【語言學習 Bot 環境變數檢查】`);
  console.log(`  JAPANESE_DB_ID: ${process.env.JAPANESE_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`  USER_JAPANESE_DB_ID: ${process.env.USER_JAPANESE_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`  KOREAN_DB_ID: ${process.env.KOREAN_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
  console.log(`  USER_KOREAN_DB_ID: ${process.env.USER_KOREAN_DB_ID ? '✅ 已設定' : '❌ 未設定'}`);
});