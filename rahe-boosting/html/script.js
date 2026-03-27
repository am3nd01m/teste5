// ==========================================
//  RAHE BOOSTING - NUI SCRIPT
// ==========================================

'use strict';

// Configs injetadas do Lua (via SendNUIMessage)
let currentStats = null;
let currentHistory = [];
let currentLeaderboard = [];
let currentShopData = null;

// Ranks e Classes (recebidos do servidor)
const RANKS = [
    { label: 'Novato',        minRep: 0    },
    { label: 'Aprendiz',      minRep: 100  },
    { label: 'Booster',       minRep: 250  },
    { label: 'Expert',        minRep: 500  },
    { label: 'Profissional',  minRep: 1000 },
    { label: 'Lendario',      minRep: 2500 },
    { label: 'Rei do Boost',  minRep: 5000 },
];

const CLASS_NAMES = {
    0: 'Compacts', 1: 'Sedans', 2: 'SUVs', 3: 'Coupes',
    4: 'Muscle', 5: 'Sports Classics', 6: 'Sports',
    7: 'Super', 8: 'Motas', 9: 'Off-road', 14: 'Vans', 22: 'Utility',
};

// ==========================================
//  LISTENER DO LUA
// ==========================================

window.addEventListener('message', function (e) {
    const data = e.data;
    if (!data || !data.action) return;

    switch (data.action) {
        case 'openTablet':
            openTablet();
            break;

        case 'openStats':
            currentStats = data.stats;
            if (data.ranks) updateRanksFromServer(data.ranks);
            openTablet('dashboard');
            renderDashboard();
            break;

        case 'showHistory':
            currentHistory = data.history || [];
            renderHistory(currentHistory, 'all');
            break;

        case 'showLeaderboard':
            currentLeaderboard = data.leaderboard || [];
            renderLeaderboard(currentLeaderboard);
            break;

        case 'openShop':
            currentShopData = { items: data.items, stock: data.stock };
            openTablet('shop');
            renderShop(data.items, data.stock);
            break;

        case 'openMenu':
            openSimpleMenu(data.title, data.options);
            break;

        case 'updateBoostHUD':
            updateBoostHUD(data);
            break;

        case 'updateRep':
            updateRepHUD(data.rep, data.rank);
            break;

        case 'levelUp':
            showLevelUp(data.newRank);
            break;

        case 'toggleMiniHUD':
            toggleMiniHUD();
            break;

        case 'forceClose':
            document.getElementById('tablet').classList.add('hidden');
            document.getElementById('simple-menu').classList.add('hidden');
            break;
    }
});

// ==========================================
//  TABLET
// ==========================================

function openTablet(defaultTab) {
    document.getElementById('tablet').classList.remove('hidden');
    switchTab(defaultTab || 'dashboard');

    // Solicitar dados se estiver no dashboard
    if (!defaultTab || defaultTab === 'dashboard') {
        fetchCallback('openHistory', {});
        fetchCallback('openLeaderboard', {});
    }
}

function closeTablet() {
    document.getElementById('tablet').classList.add('hidden');
    fetchCallback('closeUI', {});
}

// Tabs
document.querySelectorAll('.tab-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        switchTab(btn.dataset.tab);

        // Carregar dados ao mudar de tab
        if (btn.dataset.tab === 'history' && currentHistory.length === 0) {
            fetchCallback('openHistory', {});
        } else if (btn.dataset.tab === 'leaderboard' && currentLeaderboard.length === 0) {
            fetchCallback('openLeaderboard', {});
        }
    });
});

function switchTab(tabName) {
    document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.tab-content').forEach(c => c.classList.add('hidden'));

    const btn = document.querySelector(`.tab-btn[data-tab="${tabName}"]`);
    const content = document.getElementById(`tab-${tabName}`);

    if (btn) btn.classList.add('active');
    if (content) content.classList.remove('hidden');
}

document.getElementById('closeTablet').addEventListener('click', closeTablet);

// ESC para fechar
document.addEventListener('keydown', e => {
    if (e.key === 'Escape') {
        if (!document.getElementById('tablet').classList.contains('hidden')) {
            closeTablet();
        }
        if (!document.getElementById('simple-menu').classList.contains('hidden')) {
            document.getElementById('simple-menu').classList.add('hidden');
            fetchCallback('closeUI', {});
        }
    }
});

// ==========================================
//  DASHBOARD
// ==========================================

function renderDashboard() {
    if (!currentStats) return;

    const s = currentStats;

    // Rank e REP
    document.getElementById('dash-rank').textContent = s.rank || 'Novato';
    document.getElementById('dash-rep').textContent = s.reputation || 0;

    // Barra de progresso
    const rep = s.reputation || 0;
    const nextRep = s.nextRankRep || rep + 100;
    const prevRankRep = getPrevRankRep(rep);
    const pct = nextRep > prevRankRep
        ? ((rep - prevRankRep) / (nextRep - prevRankRep)) * 100
        : 100;

    document.getElementById('dash-rep-bar').style.width = Math.min(100, pct) + '%';
    document.getElementById('dash-next-rep').textContent = nextRep;
    document.getElementById('dash-next-rank').textContent = s.nextRank || 'MAX';

    // Stats
    document.getElementById('dash-total-boosts').textContent = s.totalBoosts || 0;
    document.getElementById('dash-total-cash').textContent = '$' + formatNumber(s.totalCash || 0);
    document.getElementById('dash-best-reward').textContent = '$' + formatNumber(s.bestReward || 0);

    // Classes
    renderClasses(rep);

    // Ranks
    renderRanks(rep);
}

function getPrevRankRep(rep) {
    let prev = 0;
    for (const rank of RANKS) {
        if (rep >= rank.minRep) prev = rank.minRep;
    }
    return prev;
}

function renderClasses(rep) {
    const container = document.getElementById('dash-classes');
    container.innerHTML = '';

    const CAR_CLASSES = {
        0: { label: 'Compacts', repRequired: 0 },
        1: { label: 'Sedans',   repRequired: 0 },
        2: { label: 'SUVs',     repRequired: 50 },
        3: { label: 'Coupes',   repRequired: 100 },
        4: { label: 'Muscle',   repRequired: 150 },
        5: { label: 'Sports Classics', repRequired: 200 },
        6: { label: 'Sports',   repRequired: 300 },
        7: { label: 'Super',    repRequired: 500 },
        8: { label: 'Motas',    repRequired: 0 },
        9: { label: 'Off-road', repRequired: 100 },
        14: { label: 'Vans',    repRequired: 50 },
        22: { label: 'Utility', repRequired: 0 },
    };

    Object.values(CAR_CLASSES).forEach(cls => {
        const locked = rep < cls.repRequired;
        const el = document.createElement('div');
        el.className = 'class-item' + (locked ? ' locked' : '');
        el.innerHTML = `
            ${locked ? '<i class="fas fa-lock"></i>' : '<i class="fas fa-check"></i>'}
            ${cls.label}
            ${locked ? `<span class="class-rep">${cls.repRequired} REP</span>` : ''}
        `;
        container.appendChild(el);
    });
}

function renderRanks(currentRep) {
    const container = document.getElementById('dash-ranks');
    container.innerHTML = '';

    RANKS.forEach((rank, i) => {
        const isCurrent = (currentRep >= rank.minRep) &&
            (!RANKS[i + 1] || currentRep < RANKS[i + 1].minRep);

        const el = document.createElement('div');
        el.className = 'rank-item' + (isCurrent ? ' current' : '');
        el.innerHTML = `
            <span class="rank-name">${rank.label}</span>
            <span class="rank-req">${rank.minRep > 0 ? rank.minRep + ' REP' : 'Inicial'}</span>
        `;
        container.appendChild(el);
    });
}

function updateRanksFromServer(ranks) {
    RANKS.length = 0;
    ranks.forEach(r => RANKS.push(r));
}

// ==========================================
//  HISTORICO
// ==========================================

function renderHistory(history, filter) {
    const tbody = document.getElementById('history-tbody');
    const empty = document.getElementById('history-empty');
    tbody.innerHTML = '';

    const filtered = filter === 'all'
        ? history
        : history.filter(h => h.action_type === filter);

    if (!filtered || filtered.length === 0) {
        empty.classList.remove('hidden');
        return;
    }

    empty.classList.add('hidden');
    filtered.forEach(entry => {
        const tr = document.createElement('tr');
        const isSell = entry.action_type === 'sell';
        const date = new Date(entry.created_at).toLocaleString('pt-PT');
        tr.innerHTML = `
            <td>${entry.vehicle_label}</td>
            <td>${CLASS_NAMES[entry.vehicle_class] || 'Classe ' + entry.vehicle_class}</td>
            <td><span class="badge-${entry.action_type}">${isSell ? 'Venda' : 'Desmontado'}</span></td>
            <td>${isSell ? '$' + formatNumber(entry.reward) : entry.reward + ' Mat.'}</td>
            <td style="color:#ffc800">+${entry.rep_gain}</td>
            <td style="color:rgba(255,255,255,0.4)">${date}</td>
        `;
        tbody.appendChild(tr);
    });
}

// Filter buttons
document.querySelectorAll('.filter-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        document.querySelectorAll('.filter-btn').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        renderHistory(currentHistory, btn.dataset.filter);
    });
});

// ==========================================
//  LEADERBOARD
// ==========================================

function renderLeaderboard(board) {
    const container = document.getElementById('leaderboard-list');
    container.innerHTML = '';

    if (!board || board.length === 0) {
        container.innerHTML = '<div class="empty-state"><i class="fas fa-trophy"></i><p>Sem dados ainda.</p></div>';
        return;
    }

    board.forEach((entry, i) => {
        const pos = i + 1;
        const posClass = pos === 1 ? 'top-1' : pos === 2 ? 'top-2' : pos === 3 ? 'top-3' : '';
        const posLabel = pos === 1 ? '🥇' : pos === 2 ? '🥈' : pos === 3 ? '🥉' : `#${pos}`;

        const el = document.createElement('div');
        el.className = `lb-item ${posClass}`;
        el.innerHTML = `
            <div class="lb-pos ${pos > 3 ? 'normal' : ''}">${posLabel}</div>
            <div class="lb-info">
                <div class="lb-name">${escapeHTML(entry.name || 'Desconhecido')}</div>
                <div class="lb-rank">${entry.rank || 'Novato'}</div>
            </div>
            <div class="lb-stats">
                <div class="lb-rep">${formatNumber(entry.reputation)} REP</div>
                <div class="lb-boosts">${entry.total_boosts || 0} boosts</div>
            </div>
        `;
        container.appendChild(el);
    });
}

// ==========================================
//  LOJA
// ==========================================

const SHOP_ICONS = {
    lockpick:      'fa-key',
    signal_jammer: 'fa-wifi',
    vin_scratcher: 'fa-screwdriver',
    boost_phone:   'fa-mobile-screen',
};

function renderShop(items, stock) {
    const grid = document.getElementById('shop-grid');
    grid.innerHTML = '';

    if (!items) return;

    items.forEach(item => {
        const qty = stock && stock[item.name] !== undefined ? stock[item.name] : item.stock;
        const outOfStock = qty <= 0;
        const icon = SHOP_ICONS[item.name] || 'fa-box';

        const el = document.createElement('div');
        el.className = 'shop-item' + (outOfStock ? ' out-of-stock' : '');
        el.innerHTML = `
            <div class="shop-item-icon"><i class="fas ${icon}"></i></div>
            <div class="shop-item-name">${escapeHTML(item.label)}</div>
            <div class="shop-item-stock">${outOfStock ? 'Sem stock' : 'Stock: ' + qty}</div>
            <div class="shop-item-price">$${formatNumber(item.price)}</div>
            <button class="buy-btn" ${outOfStock ? 'disabled' : ''} onclick="buyItem('${item.name}')">
                ${outOfStock ? 'Esgotado' : 'Comprar'}
            </button>
        `;
        grid.appendChild(el);
    });
}

function buyItem(itemName) {
    fetchCallback('buyItem', { item: itemName, quantity: 1 });
    // Atualizar stock visualmente
    setTimeout(() => {
        if (currentShopData) {
            if (currentShopData.stock[itemName] > 0) {
                currentShopData.stock[itemName]--;
                renderShop(currentShopData.items, currentShopData.stock);
            }
        }
    }, 300);
}

// ==========================================
//  MENU SIMPLES
// ==========================================

function openSimpleMenu(title, options) {
    const menu = document.getElementById('simple-menu');
    const titleEl = document.getElementById('menu-title');
    const optionsEl = document.getElementById('menu-options');

    titleEl.innerHTML = `<i class="fas fa-car-side"></i> ${escapeHTML(title)}`;
    optionsEl.innerHTML = '';

    options.forEach(opt => {
        if (opt.isMenuHeader) return;
        const btn = document.createElement('button');
        btn.className = 'menu-option';
        btn.innerHTML = `<i class="fas fa-circle-chevron-right"></i> ${escapeHTML(opt.header)}`;
        if (opt.txt) btn.title = opt.txt;

        btn.addEventListener('click', () => {
            if (opt.params && opt.params.event) {
                fetchCallback('menuOption', opt.params);
            }
            menu.classList.add('hidden');
            fetchCallback('closeUI', {});
        });
        optionsEl.appendChild(btn);
    });

    menu.classList.remove('hidden');
}

// ==========================================
//  BOOST HUD
// ==========================================

function updateBoostHUD(data) {
    const hud = document.getElementById('boost-hud');
    if (!data.active) {
        hud.classList.add('hidden');
        return;
    }

    hud.classList.remove('hidden');
    document.getElementById('hud-vehicle').textContent = data.vehicleLabel || '---';

    const dot   = document.getElementById('tracker-dot');
    const label = document.getElementById('tracker-label');

    if (data.trackerActive) {
        dot.classList.remove('off');
        label.textContent = 'Tracker Ativo';
    } else {
        dot.classList.add('off');
        label.textContent = 'Tracker Removido';
    }
}

function updateRepHUD(rep, rank) {
    // Pode ser usado para atualizar o HUD de REP inline se necessario
}

function toggleMiniHUD() {
    const hud = document.getElementById('boost-hud');
    hud.classList.toggle('hidden');
}

// ==========================================
//  LEVEL UP
// ==========================================

function showLevelUp(rankName) {
    const overlay = document.getElementById('levelup-overlay');
    document.getElementById('levelup-rank-name').textContent = rankName;
    overlay.classList.remove('hidden');

    setTimeout(() => {
        overlay.classList.add('hidden');
    }, 3000);
}

// ==========================================
//  UTILIDADES
// ==========================================

function formatNumber(n) {
    return Math.floor(n || 0).toLocaleString('pt-PT');
}

function escapeHTML(str) {
    if (!str) return '';
    return String(str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;');
}

function fetchCallback(name, data) {
    fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data),
    }).catch(() => {});
}

// Compatibilidade - GetParentResourceName pode nao existir em preview
function GetParentResourceName() {
    return window.resourceName || 'rahe-boosting';
}
