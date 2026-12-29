/* Equity Radar Frontend */

const state = {
  view: "radar",
  horizon: "global",
  overview: null,
  sortKey: "score",
  sortDir: "desc",
  pollTimer: null,
  btData: null,
  btPeriod: "recent",
  btIndex: "global",
  btHorizon: "1y",
  btPollTimer: null,
  adminRequired: false,
  adminToken: sessionStorage.getItem("equity_radar_admin_token") || "",
  pendingAction: null,
};

const HORIZON_COPY = {
  global: {
    title: "Vista Global (Balanceada)",
    desc: "Combina 50% valoración y solidez a corto/mediano plazo + 50% calidad (ROIC/márgenes) y crecimiento a largo plazo.",
  },
  short: {
    title: "Horizonte Corto / Mediano (1–2 años)",
    desc: "Prioriza valoración actual (P/E, P/FCF, P/S, Margen de Seguridad) y salud de balance para evitar comprar demasiado caro.",
  },
  long: {
    title: "Horizonte Largo Plazo (5–10+ años)",
    desc: "Prioriza ventaja competitiva (ROIC, márgenes, conversión a caja) y crecimiento compuesto al estilo Buffett/Munger.",
  },
};

function fmtUsd(v) {
  if (v === null || v === undefined || Number.isNaN(v)) return "N/D";
  return "$" + Number(v).toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

function fmtBillions(v) {
  if (v === null || v === undefined) return "N/D";
  const abs = Math.abs(v);
  if (abs >= 1e12) return "$" + (v / 1e12).toFixed(2) + "T";
  if (abs >= 1e9) return "$" + (v / 1e9).toFixed(1) + "B";
  if (abs >= 1e6) return "$" + (v / 1e6).toFixed(0) + "M";
  return fmtUsd(v);
}

function fmtPct(v, signed = false) {
  if (v === null || v === undefined) return "N/D";
  const pct = (v * 100).toFixed(1);
  return (signed && v > 0 ? "+" : "") + pct + "%";
}

function fmtX(v) {
  if (v === null || v === undefined) return "N/D";
  return Number(v).toFixed(1) + "x";
}

function toneClass(score) {
  if (score >= 72) return "pill-emerald";
  if (score >= 58) return "pill-amber";
  if (score >= 44) return "pill-orange";
  return "pill-rose";
}

function barColor(score) {
  if (score >= 72) return "#10b981";
  if (score >= 55) return "#f59e0b";
  if (score >= 40) return "#f97316";
  return "#f43f5e";
}

async function loadOverview() {
  const res = await fetch(`/api/overview?horizon=${encodeURIComponent(state.horizon)}`);
  const data = await res.json();
  state.overview = data;
  state.adminRequired = Boolean(data.admin_required);
  updateAdminLockUI();
  renderAll();
  syncJobProgress(data.job);
}

function updateAdminLockUI() {
  const btn = document.getElementById("adminLockBtn");
  if (!btn) return;
  if (!state.adminRequired) {
    btn.classList.add("hidden");
    return;
  }
  btn.classList.remove("hidden");
  if (state.adminToken) {
    btn.classList.add("unlocked");
    btn.textContent = "🔓 Admin";
  } else {
    btn.classList.remove("unlocked");
    btn.textContent = "🔒 Admin";
  }
}

function openAuthModal(pendingFn = null, errMsg = "") {
  state.pendingAction = pendingFn;
  const modal = document.getElementById("authModal");
  const input = document.getElementById("authTokenInput");
  const errEl = document.getElementById("authError");
  const logoutBtn = document.getElementById("authLogoutBtn");
  input.value = "";
  if (errMsg) {
    errEl.textContent = errMsg;
    errEl.classList.remove("hidden");
  } else {
    errEl.classList.add("hidden");
  }
  logoutBtn.classList.toggle("hidden", !state.adminToken);
  modal.classList.remove("hidden");
  setTimeout(() => input.focus(), 50);
}

function closeAuthModal() {
  document.getElementById("authModal").classList.add("hidden");
  state.pendingAction = null;
}

function adminHeaders() {
  const hdrs = { "Content-Type": "application/json" };
  if (state.adminToken) hdrs["X-Admin-Token"] = state.adminToken;
  return hdrs;
}

function renderAll() {
  const d = state.overview;
  if (!d) return;

  const hc = HORIZON_COPY[state.horizon] || HORIZON_COPY.global;
  document.getElementById("horizonTitle").textContent = hc.title;
  document.getElementById("horizonDesc").textContent = hc.desc;

  const mvpHint = document.getElementById("mvpHint");
  if (d.count > 0 && d.count < 20) {
    mvpHint.classList.remove("hidden");
    mvpHint.innerHTML =
      `MVP activo (${d.count} empresas): mostrando las ${d.top_buy.length} mejores vs ${d.top_avoid.length} más caras.` +
      `<button id="expandTop25Btn">Ampliar a Top 25</button>`;
    document.getElementById("expandTop25Btn").onclick = () => triggerRefresh("top25", false);
  } else {
    mvpHint.classList.add("hidden");
  }

  document.getElementById("kpiCount").textContent = d.count;
  document.getElementById("kpiAvg").textContent = d.count ? `${d.avg_score} / 100` : "--";
  document.getElementById("kpiBuy").textContent = d.buy_count;
  document.getElementById("kpiOver").textContent = d.overvalued_count;
  document.getElementById("kpiLastRun").textContent = d.last_run
    ? `Última corrida: ${d.last_run.universe} (${d.last_run.finished_at.slice(0, 10)})`
    : "Sin corridas previas";

  renderRankList("topBuyList", d.top_buy, "buy");
  renderRankList("topAvoidList", d.top_avoid, "avoid");
  renderFilings(d.recent_filings || []);
  populateSectorFilter(d.sectors || []);
  renderTable();
}

function renderRankList(containerId, items, mode) {
  const el = document.getElementById(containerId);
  if (!items || !items.length) {
    el.innerHTML = `<div class="empty-state">Aún no hay empresas suficientes. Haz clic en "Revisar SEC / Actualizar".</div>`;
    return;
  }

  el.innerHTML = items
    .map((c, idx) => {
      const mosClass =
        c.margin_of_safety === null ? "" : c.margin_of_safety >= 0.05 ? "pos" : c.margin_of_safety <= -0.2 ? "neg" : "neu";
      return `
        <article class="stock-card" data-ticker="${c.ticker}">
          <div class="stock-top">
            <div class="stock-id">
              <span class="rank-num">#${idx + 1}</span>
              <div style="min-width:0">
                <div>
                  <span class="ticker-badge">${c.ticker}</span>
                  <span class="pill ${toneClass(c.score)}" style="margin-left:6px">${c.valuation_status || ""}</span>
                </div>
                <div class="company-name">${c.name} · ${c.sector}</div>
              </div>
            </div>
            <div class="score-box">
              <div style="text-align:right">
                <div style="font-weight:700;font-size:0.92rem">${fmtUsd(c.price)}</div>
                <div style="font-size:0.73rem;color:var(--muted)">DCF ${fmtUsd(c.intrinsic_value)}</div>
              </div>
              <span class="score-chip ${toneClass(c.score)}">${c.score}</span>
            </div>
          </div>
          <div class="stock-metrics">
            <span>P/E <strong>${fmtX(c.pe)}</strong></span>
            <span>P/S <strong>${fmtX(c.ps)}</strong></span>
            <span>P/FCF <strong>${fmtX(c.p_fcf)}</strong></span>
            <span>ROIC <strong>${fmtPct(c.roic)}</strong></span>
            <span>Margen Seg. <strong class="${mosClass}">${fmtPct(c.margin_of_safety, true)}</strong></span>
          </div>
          <div class="stock-reason">${c.reason || ""}</div>
        </article>
      `;
    })
    .join("");

  el.querySelectorAll(".stock-card").forEach((card) => {
    card.addEventListener("click", () => openCompanyDetail(card.dataset.ticker));
  });
}

function renderFilings(filings) {
  const el = document.getElementById("filingsStrip");
  if (!filings.length) {
    el.innerHTML = `<div class="empty-state">Sin reportes SEC registrados todavía.</div>`;
    return;
  }
  el.innerHTML = filings
    .map(
      (f) => `
      <a class="filing-chip" href="${f.url}" target="_blank" rel="noopener noreferrer">
        <div>
          <span class="filing-form">${f.form}</span>
          <strong>${f.ticker}</strong>
          ${f.is_new ? '<span class="pill pill-emerald" style="margin-left:4px">NUEVO</span>' : ""}
        </div>
        <span class="filing-date">${f.filing_date}</span>
      </a>
    `
    )
    .join("");
}

function populateSectorFilter(sectors) {
  const sel = document.getElementById("sectorFilter");
  const cur = sel.value;
  sel.innerHTML =
    `<option value="">Todos los sectores</option>` +
    sectors.map((s) => `<option value="${s}" ${s === cur ? "selected" : ""}>${s}</option>`).join("");
}

function renderTable() {
  const d = state.overview;
  if (!d) return;
  const q = (document.getElementById("searchInput").value || "").trim().toLowerCase();
  const sector = document.getElementById("sectorFilter").value;

  let rows = (d.all_companies || []).filter((c) => {
    if (sector && c.sector !== sector) return false;
    if (q && !c.ticker.toLowerCase().includes(q) && !c.name.toLowerCase().includes(q)) return false;
    return true;
  });

  const key = state.sortKey;
  const dir = state.sortDir === "asc" ? 1 : -1;
  rows.sort((a, b) => {
    let va = key === "short" ? a.scores?.short : key === "long" ? a.scores?.long : a[key];
    let vb = key === "short" ? b.scores?.short : key === "long" ? b.scores?.long : b[key];
    if (typeof va === "string" || typeof vb === "string") {
      return String(va || "").localeCompare(String(vb || "")) * dir;
    }
    if (va === null || va === undefined) return 1;
    if (vb === null || vb === undefined) return -1;
    return (va - vb) * dir;
  });

  const tbody = document.getElementById("tableBody");
  if (!rows.length) {
    tbody.innerHTML = `<tr><td colspan="13" class="empty-state">No hay coincidencias.</td></tr>`;
    return;
  }

  tbody.innerHTML = rows
    .map((c) => {
      const mosCls =
        c.margin_of_safety === null ? "" : c.margin_of_safety >= 0.05 ? "pos" : c.margin_of_safety <= -0.2 ? "neg" : "neu";
      return `
        <tr data-ticker="${c.ticker}">
          <td>
            <strong>${c.ticker}</strong>
            <div style="font-size:0.75rem;color:var(--muted)">${c.name}</div>
          </td>
          <td class="num">${fmtUsd(c.price)}</td>
          <td class="num">${fmtUsd(c.intrinsic_value)}</td>
          <td class="num ${mosCls}">${fmtPct(c.margin_of_safety, true)}</td>
          <td class="num"><span class="pill ${toneClass(c.score)}">${c.score}</span></td>
          <td class="num">${c.scores?.short ?? "--"}</td>
          <td class="num">${c.scores?.long ?? "--"}</td>
          <td class="num">${fmtX(c.pe)}</td>
          <td class="num">${fmtX(c.ps)}</td>
          <td class="num">${fmtX(c.p_fcf)}</td>
          <td class="num">${fmtPct(c.roic)}</td>
          <td class="num">${fmtPct(c.rev_cagr_3y, true)}</td>
          <td><span class="pill ${toneClass(c.pillars?.valuation || 50)}">${c.valuation_status}</span></td>
        </tr>
      `;
    })
    .join("");

  tbody.querySelectorAll("tr[data-ticker]").forEach((tr) => {
    tr.addEventListener("click", () => openCompanyDetail(tr.dataset.ticker));
  });
}

function buildFinancialsSvg(history) {
  if (!history || !history.length) {
    return `<div class="empty-state">Sin serie histórica suficiente.</div>`;
  }
  const vals = [];
  history.forEach((h) => {
    if (h.revenue) vals.push(h.revenue);
    if (h.net_income) vals.push(Math.abs(h.net_income));
    if (h.fcf) vals.push(Math.abs(h.fcf));
  });
  const maxVal = Math.max(...vals, 1);
  const W = 440;
  const H = 170;
  const padL = 12;
  const padB = 26;
  const plotH = H - padB - 14;
  const groupW = (W - padL * 2) / history.length;

  const bars = history
    .map((h, i) => {
      const gx = padL + i * groupW + groupW * 0.14;
      const bw = Math.min(18, (groupW * 0.72) / 3 - 2);
      const revH = h.revenue > 0 ? (h.revenue / maxVal) * plotH : 0;
      const niH = h.net_income > 0 ? (h.net_income / maxVal) * plotH : 0;
      const fcfH = h.fcf > 0 ? (h.fcf / maxVal) * plotH : 0;
      const base = H - padB;
      return `
        <rect x="${gx}" y="${base - revH}" width="${bw}" height="${revH}" rx="3" fill="#3b82f6">
          <title>Ingresos ${h.year}: ${fmtBillions(h.revenue)}</title>
        </rect>
        <rect x="${gx + bw + 3}" y="${base - niH}" width="${bw}" height="${niH}" rx="3" fill="#10b981">
          <title>Utilidad Neta ${h.year}: ${fmtBillions(h.net_income)}</title>
        </rect>
        <rect x="${gx + (bw + 3) * 2}" y="${base - fcfH}" width="${bw}" height="${fcfH}" rx="3" fill="#a855f7">
          <title>Free Cash Flow ${h.year}: ${fmtBillions(h.fcf)}</title>
        </rect>
        <text x="${gx + bw * 1.5}" y="${H - 8}" fill="#8ea0ba" font-size="11" text-anchor="middle">${h.year}</text>
      `;
    })
    .join("");

  return `
    <svg viewBox="0 0 ${W} ${H}" style="width:100%;height:auto">
      <line x1="${padL}" y1="${H - padB}" x2="${W - padL}" y2="${H - padB}" stroke="#223047" />
      ${bars}
    </svg>
    <div style="display:flex;gap:14px;font-size:0.75rem;color:var(--muted);margin-top:4px">
      <span><b style="color:#3b82f6">■</b> Ingresos</span>
      <span><b style="color:#10b981">■</b> Utilidad Neta</span>
      <span><b style="color:#a855f7">■</b> Free Cash Flow</span>
      <span style="margin-left:auto">Escala máx: ${fmtBillions(maxVal)}</span>
    </div>
  `;
}

function buildPriceSparkline(series, intrinsic) {
  if (!series || series.length < 2) return `<div class="empty-state">Sin historial de precio.</div>`;
  const prices = series.map((p) => p.close);
  const minP = Math.min(...prices);
  const maxP = Math.max(...prices);
  const span = maxP - minP || 1;
  const W = 440;
  const H = 130;
  const pad = 12;

  const pts = series
    .map((p, i) => {
      const x = pad + (i / (series.length - 1)) * (W - pad * 2);
      const y = H - pad - ((p.close - minP) / span) * (H - pad * 2);
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    })
    .join(" ");

  let ivLine = "";
  if (intrinsic && intrinsic >= minP * 0.85 && intrinsic <= maxP * 1.15) {
    const clamped = Math.max(minP, Math.min(maxP, intrinsic));
    const yIv = H - pad - ((clamped - minP) / span) * (H - pad * 2);
    ivLine = `<line x1="${pad}" y1="${yIv.toFixed(1)}" x2="${W - pad}" y2="${yIv.toFixed(1)}" stroke="#f59e0b" stroke-dasharray="5,4" stroke-width="1.5" />`;
  }

  const rising = prices[prices.length - 1] >= prices[0];
  const color = rising ? "#10b981" : "#f43f5e";

  return `
    <svg viewBox="0 0 ${W} ${H}" style="width:100%;height:auto">
      ${ivLine}
      <polyline fill="none" stroke="${color}" stroke-width="2.4" points="${pts}" />
    </svg>
    <div style="display:flex;justify-content:space-between;font-size:0.75rem;color:var(--muted)">
      <span>Mín 52s: ${fmtUsd(minP)}</span>
      <span>Valor DCF: <strong style="color:#f59e0b">${fmtUsd(intrinsic)}</strong></span>
      <span>Máx 52s: ${fmtUsd(maxP)}</span>
    </div>
  `;
}

async function openCompanyDetail(ticker) {
  const modal = document.getElementById("detailModal");
  const content = document.getElementById("modalContent");
  content.innerHTML = `<div class="empty-state">Cargando ficha de ${ticker}...</div>`;
  modal.classList.remove("hidden");

  const res = await fetch(`/api/company/${encodeURIComponent(ticker)}`);
  const c = await res.json();
  const sc = c.scoring || {};
  const scores = sc.scores || {};
  const pillars = sc.pillars || {};
  const fil = c.filings || {};

  const pillarRows = [
    ["Valoración", pillars.valuation],
    ["Calidad / Moat", pillars.quality],
    ["Solidez Balance", pillars.health],
    ["Crecimiento", pillars.growth],
  ]
    .map(
      ([label, val]) => `
      <div class="pillar-row">
        <span class="pillar-name">${label}</span>
        <div class="pillar-bar">
          <div class="pillar-fill" style="width:${val || 0}%;background:${barColor(val || 0)}"></div>
        </div>
        <span class="pillar-val">${val ?? "--"}</span>
      </div>
    `
    )
    .join("");

  const secLinks = [];
  if (fil.latest_10k) {
    secLinks.push(`<a class="sec-link" href="${fil.latest_10k.url}" target="_blank">10-K Anual (${fil.latest_10k.filing_date})</a>`);
  }
  if (fil.latest_10q) {
    secLinks.push(`<a class="sec-link" href="${fil.latest_10q.url}" target="_blank">10-Q Trimestral (${fil.latest_10q.filing_date})</a>`);
  }
  if (fil.edgar_browse_url) {
    secLinks.push(`<a class="sec-link" href="${fil.edgar_browse_url}" target="_blank">Ver todo en SEC EDGAR ↗</a>`);
  }

  content.innerHTML = `
    <div class="modal-header">
      <div>
        <div class="modal-title">${c.ticker} · ${c.name}</div>
        <div style="font-size:0.84rem;color:var(--muted);margin-top:3px">
          ${c.sector} · Cap. Bursátil ${fmtBillions(c.market_cap)} · ${c.period_label || ""}
        </div>
        <div class="sec-links">${secLinks.join("")}</div>
      </div>
      <div class="modal-price-box">
        <div class="modal-price">${fmtUsd(c.price)}</div>
        <div style="font-size:0.82rem;color:var(--muted)">
          Valor Intrínseco DCF: <strong>${fmtUsd(c.intrinsic_value)}</strong>
          (<span class="${c.margin_of_safety >= 0 ? "pos" : "neg"}">${fmtPct(c.margin_of_safety, true)}</span>)
        </div>
        <div style="margin-top:5px">
          <span class="pill ${toneClass(scores.global)}">${sc.verdicts?.global?.label || ""}</span>
        </div>
      </div>
    </div>

    <div class="modal-grid-3">
      <div class="sub-box">
        <h3>Índice Global</h3>
        <div style="font-size:1.7rem;font-weight:800;color:${barColor(scores.global)}">${scores.global} / 100</div>
        <p style="font-size:0.8rem;color:var(--muted);margin-top:6px">${sc.valuation_status || ""}</p>
      </div>
      <div class="sub-box">
        <h3>Corto / Mediano (1–2 años)</h3>
        <div style="font-size:1.7rem;font-weight:800;color:${barColor(scores.short)}">${scores.short} / 100</div>
        <p style="font-size:0.8rem;color:#cbd5e1;margin-top:6px">${sc.horizon_notes?.short || ""}</p>
      </div>
      <div class="sub-box">
        <h3>Largo Plazo (5–10+ años)</h3>
        <div style="font-size:1.7rem;font-weight:800;color:${barColor(scores.long)}">${scores.long} / 100</div>
        <p style="font-size:0.8rem;color:#cbd5e1;margin-top:6px">${sc.horizon_notes?.long || ""}</p>
      </div>
    </div>

    <div class="modal-grid-2">
      <div class="sub-box">
        <h3>Desglose de 4 Pilares</h3>
        ${pillarRows}
      </div>
      <div class="sub-box">
        <h3>Precio 1 Año vs. Valor Intrínseco</h3>
        ${buildPriceSparkline(c.price_history, c.intrinsic_value)}
      </div>
    </div>

    <div class="modal-grid-2">
      <div class="sub-box">
        <h3>Por qué SÍ (Fortalezas)</h3>
        <ul class="bullet-list">${(sc.pros || []).map((p) => `<li>${p}</li>`).join("")}</ul>
      </div>
      <div class="sub-box">
        <h3>Por qué NO (Riesgos / Alertas)</h3>
        <ul class="bullet-list">${(sc.cons || []).map((p) => `<li>${p}</li>`).join("")}</ul>
      </div>
    </div>

    <div class="modal-grid-2">
      <div class="sub-box">
        <h3>Evolución Financiera SEC (10-K)</h3>
        ${buildFinancialsSvg(c.annual_history)}
      </div>
      <div class="sub-box">
        <h3>Métricas Fundamentales Clave</h3>
        <div class="metric-kv-grid">
          <div class="mkv"><div class="mkv-k">P/E (TTM)</div><div class="mkv-v">${fmtX(c.pe)}</div></div>
          <div class="mkv"><div class="mkv-k">PEG (P/E vs Crec.)</div><div class="mkv-v">${fmtX(c.peg)}</div></div>
          <div class="mkv"><div class="mkv-k">P/S (Ingresos)</div><div class="mkv-v">${fmtX(c.ps)}</div></div>
          <div class="mkv"><div class="mkv-k">P/FCF</div><div class="mkv-v">${fmtX(c.p_fcf)}</div></div>
          <div class="mkv"><div class="mkv-k">Regla del 40</div><div class="mkv-v">${c.rule_of_40 !== null && c.rule_of_40 !== undefined ? c.rule_of_40.toFixed(1) : "N/D"}</div></div>
          <div class="mkv"><div class="mkv-k">ROIC / ROE</div><div class="mkv-v">${fmtPct(c.roic)}</div></div>
          <div class="mkv"><div class="mkv-k">Margen Operativo</div><div class="mkv-v">${fmtPct(c.op_margin)}</div></div>
          <div class="mkv"><div class="mkv-k">Margen Neto</div><div class="mkv-v">${fmtPct(c.net_margin)}</div></div>
          <div class="mkv"><div class="mkv-k">Ingresos TTM</div><div class="mkv-v">${fmtBillions(c.revenue_ttm)}</div></div>
          <div class="mkv"><div class="mkv-k">FCF TTM</div><div class="mkv-v">${fmtBillions(c.fcf_ttm)}</div></div>
          <div class="mkv"><div class="mkv-k">Deuda Neta/EBITDA</div><div class="mkv-v">${fmtX(c.net_debt_ebitda)}</div></div>
          <div class="mkv"><div class="mkv-k">Acciones (3 años)</div><div class="mkv-v">${fmtPct(c.share_change_3y, true)}</div></div>
        </div>
      </div>
    </div>
  `;
}

function closeModal() {
  document.getElementById("detailModal").classList.add("hidden");
}

function syncJobProgress(job) {
  const wrap = document.getElementById("progressBarWrap");
  const fill = document.getElementById("progressFill");
  const text = document.getElementById("progressText");
  const btn = document.getElementById("refreshBtn");

  if (job && job.running) {
    wrap.classList.remove("hidden");
    const pct = job.total ? Math.round((job.current / job.total) * 100) : 8;
    fill.style.width = `${pct}%`;
    text.textContent = job.message || "Analizando...";
    btn.disabled = true;
    if (!state.pollTimer) {
      state.pollTimer = setInterval(pollStatus, 1200);
    }
  } else {
    btn.disabled = false;
    if (state.pollTimer) {
      clearInterval(state.pollTimer);
      state.pollTimer = null;
      wrap.classList.add("hidden");
      loadOverview();
    } else {
      wrap.classList.add("hidden");
    }
  }
}

async function pollStatus() {
  const res = await fetch("/api/status");
  const job = await res.json();
  syncJobProgress(job);
}

async function triggerRefresh(universeSpec, force = true) {
  if (state.adminRequired && !state.adminToken) {
    openAuthModal(() => triggerRefresh(universeSpec, force));
    return;
  }
  let universe = universeSpec;
  let limit = null;
  if (universeSpec.includes(":")) {
    const parts = universeSpec.split(":");
    universe = parts[0];
    limit = parseInt(parts[1], 10);
  }
  const res = await fetch("/api/refresh", {
    method: "POST",
    headers: adminHeaders(),
    body: JSON.stringify({ universe, limit, force }),
  });
  const data = await res.json();
  if (res.status === 401 || res.status === 403) {
    state.adminToken = "";
    sessionStorage.removeItem("equity_radar_admin_token");
    updateAdminLockUI();
    openAuthModal(() => triggerRefresh(universeSpec, force), data.error || "Token inválido");
    return;
  }
  syncJobProgress(data.job);
}

// Event bindings
document.querySelectorAll(".h-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll(".h-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    state.horizon = btn.dataset.horizon;
    loadOverview();
  });
});

document.getElementById("refreshBtn").addEventListener("click", () => {
  const spec = document.getElementById("universeSelect").value;
  triggerRefresh(spec, true);
});

document.getElementById("searchInput").addEventListener("input", renderTable);
document.getElementById("sectorFilter").addEventListener("change", renderTable);

document.querySelectorAll("th[data-sort]").forEach((th) => {
  th.addEventListener("click", () => {
    const key = th.dataset.sort;
    if (state.sortKey === key) {
      state.sortDir = state.sortDir === "desc" ? "asc" : "desc";
    } else {
      state.sortKey = key;
      state.sortDir = key === "ticker" ? "asc" : "desc";
    }
    renderTable();
  });
});

document.getElementById("modalClose").addEventListener("click", closeModal);
document.getElementById("modalBackdrop").addEventListener("click", closeModal);
document.addEventListener("keydown", (e) => {
  if (e.key === "Escape") closeModal();
});

/* ---------------- BACKTESTING TAB ---------------- */

function switchView(view) {
  state.view = view;
  document.querySelectorAll(".v-btn").forEach((b) => b.classList.toggle("active", b.dataset.view === view));
  document.getElementById("radarView").classList.toggle("hidden", view !== "radar");
  document.getElementById("radarControls").classList.toggle("hidden", view !== "radar");
  document.getElementById("backtestView").classList.toggle("hidden", view !== "backtest");
  if (view === "backtest") {
    loadBacktest();
  }
}

async function loadBacktest() {
  const res = await fetch(`/api/backtest?period=${encodeURIComponent(state.btPeriod)}`);
  const payload = await res.json();
  syncBtProgress(payload.job);
  if (payload.exists && payload.data) {
    state.btData = payload.data;
    renderBacktest();
  } else {
    document.getElementById("btMetaLine").textContent =
      "No hay backtest guardado todavía para este periodo. Pulsa 'Correr Backtest' para generarlo.";
  }
}

function buildEquityCurveSvg(curve) {
  if (!curve || curve.length < 2) {
    return `<div class="empty-state">Sin curva acumulada disponible.</div>`;
  }
  const allVals = [];
  curve.forEach((pt) => {
    ["top", "bottom", "ew", "spy"].forEach((k) => {
      if (pt[k] !== null && pt[k] !== undefined) allVals.push(pt[k]);
    });
  });
  const minV = Math.min(...allVals, 80) * 0.92;
  const maxV = Math.max(...allVals, 120) * 1.05;
  const span = maxV - minV || 1;
  const W = 520;
  const H = 220;
  const padL = 44;
  const padR = 16;
  const padT = 14;
  const padB = 28;
  const plotW = W - padL - padR;
  const plotH = H - padT - padB;

  const toXY = (i, val) => {
    const x = padL + (i / (curve.length - 1)) * plotW;
    const y = padT + plotH - ((val - minV) / span) * plotH;
    return [x, y];
  };

  const makeLine = (key, color, dash = "") => {
    const pts = curve.map((pt, i) => toXY(i, pt[key]).map((v) => v.toFixed(1)).join(",")).join(" ");
    return `<polyline fill="none" stroke="${color}" stroke-width="2.6" ${dash ? `stroke-dasharray="${dash}"` : ""} points="${pts}" />`;
  };

  const gridLines = [0, 0.25, 0.5, 0.75, 1].map((t) => {
    const val = minV + t * span;
    const y = padT + plotH - t * plotH;
    return `
      <line x1="${padL}" y1="${y.toFixed(1)}" x2="${W - padR}" y2="${y.toFixed(1)}" stroke="#1e293b" />
      <text x="${padL - 6}" y="${(y + 4).toFixed(1)}" fill="#8ea0ba" font-size="10" text-anchor="end">${Math.round(val)}</text>
    `;
  }).join("");

  const xLabels = curve.map((pt, i) => {
    const [x] = toXY(i, minV);
    return `<text x="${x.toFixed(1)}" y="${H - 8}" fill="#8ea0ba" font-size="10" text-anchor="middle">${pt.label}</text>`;
  }).join("");

  const last = curve[curve.length - 1];
  return `
    <svg viewBox="0 0 ${W} ${H}" style="width:100%;height:auto">
      ${gridLines}
      ${xLabels}
      ${makeLine("ew", "#3b82f6", "4,4")}
      ${makeLine("spy", "#f59e0b", "6,3")}
      ${makeLine("bottom", "#f43f5e")}
      ${makeLine("top", "#10b981")}
    </svg>
    <div style="display:flex;flex-wrap:wrap;gap:14px;font-size:0.78rem;color:var(--muted);margin-top:8px">
      <span><b style="color:#10b981">━</b> Top 25% Comprar: <strong style="color:#10b981">${last.top}</strong></span>
      <span><b style="color:#f43f5e">━</b> Bottom 25% No Comprar: <strong style="color:#f43f5e">${last.bottom}</strong></span>
      <span><b style="color:#f59e0b">┄</b> S&amp;P 500 (SPY): <strong style="color:#f59e0b">${last.spy}</strong></span>
      <span><b style="color:#3b82f6">┄</b> Promedio Universo: <strong style="color:#93c5fd">${last.ew}</strong></span>
    </div>
  `;
}

function fmtIc(v) {
  if (v === null || v === undefined) return "N/D";
  return (v > 0 ? "+" : "") + Number(v).toFixed(2);
}

function icClass(v) {
  if (v === null || v === undefined) return "";
  if (v >= 0.12) return "pos";
  if (v <= -0.08) return "neg";
  return "neu";
}

function renderBacktest() {
  const bt = state.btData;
  if (!bt) return;

  const idxData = (bt.indices || {})[state.btIndex] || {};
  const hData = idxData[state.btHorizon] || {};
  const eqCurve = (idxData["1y"] || {}).equity_curve || [];

  const mv = bt.model_version ? ` · Modelo ${bt.model_version}` : "";
  const oosTxt = bt.out_of_sample
    ? ` · Out-of-Sample estricto: ${bt.out_of_sample.companies_count} empresas no vistas`
    : "";
  document.getElementById("btMetaLine").textContent =
    `Universo: ${bt.universe}${mv} · ${bt.companies_count} empresas · ${bt.observations_count} observaciones empresa-año${oosTxt} · Generado ${bt.generated_at.slice(0, 10)}`;

  document.getElementById("btKpiTop").textContent = fmtPct(hData.avg_top, true);
  document.getElementById("btKpiTopSub").textContent = `Promedio de ${hData.cohorts || 0} cohortes (${state.btHorizon})`;
  document.getElementById("btKpiBot").textContent = fmtPct(hData.avg_bottom, true);

  const spreadEl = document.getElementById("btKpiSpread");
  spreadEl.textContent = fmtPct(hData.avg_spread, true);
  spreadEl.className = "kpi-value " + ((hData.avg_spread || 0) >= 0 ? "pos" : "neg");
  document.getElementById("btKpiSpy").textContent = `Benchmark S&P 500 (SPY): ${fmtPct(hData.avg_spy, true)}`;

  document.getElementById("btKpiIc").textContent = fmtIc(hData.mean_ic);
  document.getElementById("btKpiWin").textContent =
    `Top venció a Bottom en ${fmtPct(hData.win_rate_vs_bottom)} de los años`;

  document.getElementById("btInsightsList").innerHTML = (bt.insights || [])
    .map((line) => `<li>${line}</li>`)
    .join("");

  document.getElementById("btEquityChart").innerHTML = buildEquityCurveSvg(eqCurve);

  const hLabelMap = { "1y": "1 año", "2y": "2 años", "3y": "3 años", "5y": "5 años" };
  document.getElementById("btYearHorizLabel").textContent = hLabelMap[state.btHorizon] || state.btHorizon;
  document.getElementById("btSignalHoriz").textContent = hLabelMap[state.btHorizon] || state.btHorizon;

  const yearly = hData.yearly || [];
  document.getElementById("btYearlyBody").innerHTML = yearly.length
    ? yearly
        .map(
          (r) => `
        <tr>
          <td><strong>${r.year}</strong></td>
          <td class="num pos">${fmtPct(r.top_return, true)}</td>
          <td class="num ${r.bottom_return >= 0 ? "" : "neg"}">${fmtPct(r.bottom_return, true)}</td>
          <td class="num ${r.spread >= 0 ? "pos" : "neg"}">${fmtPct(r.spread, true)}</td>
          <td class="num">${fmtPct(r.spy_return, true)}</td>
          <td class="num ${icClass(r.ic)}">${fmtIc(r.ic)}</td>
          <td class="tickers-mini">${(r.top_tickers || []).join(", ")}</td>
        </tr>
      `
        )
        .join("")
    : `<tr><td colspan="7" class="empty-state">Sin cohortes completas para este horizonte.</td></tr>`;

  // Factors table merged across 1y, 2y, 3y, 5y, sorted by currently selected horizon IC
  const f1 = Object.fromEntries((bt.factors?.["1y"] || []).map((x) => [x.key, x]));
  const f2 = Object.fromEntries((bt.factors?.["2y"] || []).map((x) => [x.key, x]));
  const f3 = Object.fromEntries((bt.factors?.["3y"] || []).map((x) => [x.key, x]));
  const f5 = Object.fromEntries((bt.factors?.["5y"] || []).map((x) => [x.key, x]));
  const activeRows = bt.factors?.[state.btHorizon] || bt.factors?.["3y"] || [];

  document.getElementById("btFactorsBody").innerHTML = activeRows
    .map((row) => {
      const r1 = f1[row.key] || {};
      const r2 = f2[row.key] || {};
      const r3 = f3[row.key] || {};
      const r5 = f5[row.key] || {};
      const pillTone =
        row.signal_tone === "emerald"
          ? "pill-emerald"
          : row.signal_tone === "amber"
          ? "pill-amber"
          : row.signal_tone === "rose"
          ? "pill-rose"
          : "pill-neutral";
      return `
        <tr>
          <td><strong>${row.label}</strong></td>
          <td>${row.group}</td>
          <td style="font-size:0.76rem;color:var(--muted)">${row.direction}</td>
          <td class="num ${icClass(r1.mean_ic)}">${fmtIc(r1.mean_ic)}</td>
          <td class="num ${(r1.avg_spread || 0) >= 0 ? "pos" : "neg"}">${fmtPct(r1.avg_spread, true)}</td>
          <td class="num ${icClass(r2.mean_ic)}">${fmtIc(r2.mean_ic)}</td>
          <td class="num ${icClass(r3.mean_ic)}">${fmtIc(r3.mean_ic)}</td>
          <td class="num ${(r3.avg_spread || 0) >= 0 ? "pos" : "neg"}">${fmtPct(r3.avg_spread, true)}</td>
          <td class="num ${icClass(r5.mean_ic)}">${fmtIc(r5.mean_ic)}</td>
          <td><span class="pill ${pillTone}">${row.signal_label}</span></td>
        </tr>
      `;
    })
    .join("");
}

function syncBtProgress(job) {
  const wrap = document.getElementById("progressBarWrap");
  const fill = document.getElementById("progressFill");
  const text = document.getElementById("progressText");
  const btn = document.getElementById("btRunBtn");

  if (job && job.running) {
    wrap.classList.remove("hidden");
    const pct = job.total ? Math.round((job.current / job.total) * 100) : 8;
    fill.style.width = `${pct}%`;
    text.textContent = "Backtest · " + (job.message || "Procesando...");
    btn.disabled = true;
    if (!state.btPollTimer) {
      state.btPollTimer = setInterval(async () => {
        const r = await fetch("/api/backtest/status");
        const j = await r.json();
        syncBtProgress(j);
      }, 1400);
    }
  } else {
    btn.disabled = false;
    if (state.btPollTimer) {
      clearInterval(state.btPollTimer);
      state.btPollTimer = null;
      wrap.classList.add("hidden");
      loadBacktest();
    }
  }
}

document.querySelectorAll(".v-btn").forEach((btn) => {
  btn.addEventListener("click", () => switchView(btn.dataset.view));
});

document.querySelectorAll("#btPeriodSwitch .h-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll("#btPeriodSwitch .h-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    state.btPeriod = btn.dataset.btPeriod;
    loadBacktest();
  });
});

document.querySelectorAll("#btIndexSwitch .h-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll("#btIndexSwitch .h-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    state.btIndex = btn.dataset.btIndex;
    renderBacktest();
  });
});

document.querySelectorAll("#btHorizonSwitch .h-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll("#btHorizonSwitch .h-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    state.btHorizon = btn.dataset.btHorizon;
    renderBacktest();
  });
});

async function triggerBacktestRun() {
  if (state.adminRequired && !state.adminToken) {
    openAuthModal(() => triggerBacktestRun());
    return;
  }
  const spec = document.getElementById("btUniverseSelect").value;
  let universe = spec;
  let limit = null;
  if (spec.includes(":")) {
    const parts = spec.split(":");
    universe = parts[0];
    limit = parseInt(parts[1], 10);
  }
  const res = await fetch("/api/backtest/run", {
    method: "POST",
    headers: adminHeaders(),
    body: JSON.stringify({ universe, limit }),
  });
  const data = await res.json();
  if (res.status === 401 || res.status === 403) {
    state.adminToken = "";
    sessionStorage.removeItem("equity_radar_admin_token");
    updateAdminLockUI();
    openAuthModal(() => triggerBacktestRun(), data.error || "Token inválido");
    return;
  }
  syncBtProgress(data.job);
}

document.getElementById("btRunBtn").addEventListener("click", triggerBacktestRun);

document.getElementById("adminLockBtn").addEventListener("click", () => openAuthModal(null));
document.getElementById("authClose").addEventListener("click", closeAuthModal);
document.getElementById("authBackdrop").addEventListener("click", closeAuthModal);
document.getElementById("authLogoutBtn").addEventListener("click", () => {
  state.adminToken = "";
  sessionStorage.removeItem("equity_radar_admin_token");
  updateAdminLockUI();
  closeAuthModal();
});
document.getElementById("authForm").addEventListener("submit", async (e) => {
  e.preventDefault();
  const token = document.getElementById("authTokenInput").value.trim();
  const errEl = document.getElementById("authError");
  const res = await fetch("/api/auth/check", {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Admin-Token": token },
    body: "{}",
  });
  const data = await res.json();
  if (res.ok && data.ok) {
    state.adminToken = token;
    sessionStorage.setItem("equity_radar_admin_token", token);
    updateAdminLockUI();
    const fn = state.pendingAction;
    closeAuthModal();
    if (fn) fn();
  } else {
    errEl.textContent = data.message || "Token inválido";
    errEl.classList.remove("hidden");
  }
});

loadOverview();
