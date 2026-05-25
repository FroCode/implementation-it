/**
 * oracle_app.js - Oracle VM HA Server Pool Simulator Engine
 * Simulates all four failover scenarios, heartbeat monitoring,
 * shared storage events, and master failure as per Oracle VM HA spec.
 */

'use strict';

// ─── STATE ────────────────────────────────────────────────────────────────────
const ovmState = {
  servers: {
    server1: { status: 'active', role: 'master', vms: 3 },
    server2: { status: 'active', role: 'member', vms: 2 },
    server3: { status: 'active', role: 'member', vms: 2 },
  },
  heartbeatRunning: false,
  storageOk: true,
  haActive: true,
  heartbeatInterval: null,
  hbTick: 0,
};

// ─── DOM HELPERS ──────────────────────────────────────────────────────────────
const $$ = (id) => document.getElementById(id);

function addLog(msg, level = 'info') {
  const con = $$('ovm-log-console');
  if (!con) return;
  const colours = { info: '#93c5fd', success: '#34d399', warning: '#fbbf24', danger: '#f87171', system: '#c084fc' };
  const d = document.createElement('div');
  d.className = 'log-line';
  const ts = new Date().toLocaleTimeString();
  d.innerHTML = `<span style="color:${colours[level] || '#9ca3af'}">[${ts}] ${msg}</span>`;
  con.appendChild(d);
  con.scrollTop = con.scrollHeight;
}

// ─── TELEMETRY ────────────────────────────────────────────────────────────────
function updateOvmTelemetry() {
  const s = ovmState.servers;
  const active = Object.values(s).filter(sv => sv.status === 'active').length;
  const total = Object.keys(s).length;

  const haLive = ovmState.haActive && ovmState.storageOk && s.server1.status === 'active';

  const activeServersEl = $$('ovm-active-servers');
  if (activeServersEl) {
    activeServersEl.textContent = `${active} / ${total}`;
    activeServersEl.className = `metric-value ${active === total ? 'text-success' : active > 0 ? 'text-warning' : 'text-danger'}`;
  }

  const poolEl = $$('ovm-pool-status');
  if (poolEl) {
    poolEl.textContent  = active === total ? 'Healthy' : active > 0 ? 'Degraded' : 'Critical';
    poolEl.className    = `metric-value ${active === total ? 'text-success' : active > 0 ? 'text-warning' : 'text-danger'}`;
  }

  const haEl = $$('ovm-ha-status');
  if (haEl) {
    haEl.textContent = haLive ? 'Active' : ovmState.storageOk === false ? 'Storage Error' : 'Disrupted';
    haEl.className   = `metric-value ${haLive ? 'text-success' : 'text-danger'}`;
  }

  const hbEl = $$('ovm-hb-status');
  if (hbEl) {
    hbEl.textContent = ovmState.heartbeatRunning ? 'Running' : 'Stopped';
    hbEl.className   = `metric-value ${ovmState.heartbeatRunning ? 'text-success' : 'text-warning'}`;
  }

  const stEl = $$('ovm-storage-status');
  if (stEl) {
    stEl.textContent = ovmState.storageOk ? 'Mounted' : 'FAILED';
    stEl.className   = `metric-value ${ovmState.storageOk ? 'text-success' : 'text-danger'}`;
  }

  const quorumEl = $$('ovm-quorum');
  if (quorumEl) {
    quorumEl.textContent = active >= 2 ? 'Established' : 'LOST';
    quorumEl.className   = `metric-value ${active >= 2 ? 'text-success' : 'text-danger'}`;
  }
}

// ─── SERVER VISUAL ────────────────────────────────────────────────────────────
function applyServerVisual(srvId) {
  const svIdx  = { server1: '1', server2: '2', server3: '3' }[srvId];
  const sv     = ovmState.servers[srvId];
  const rectEl = $$(`ovm-s${svIdx}-rect`);
  const statEl = $$(`ovm-s${svIdx}-status`);
  const iconEl = $$(`ovm-s${svIdx}-icon`);
  const roleEl = srvId === 'server1' ? $$('ovm-s1-role') : null;

  const colorMap = { active: '#22c55e', failed: '#ef4444', restarting: '#f59e0b' };
  const bgMap    = { active: '#0d1a0f', failed: '#1a0808', restarting: '#1a1308' };
  const colour   = colorMap[sv.status] || '#6b7280';
  const bg       = bgMap[sv.status]    || '#111';

  if (rectEl) { rectEl.setAttribute('stroke', colour); rectEl.setAttribute('fill', bg); }
  if (iconEl) iconEl.style.color = colour;

  if (statEl) {
    const labels = {
      active:     `Online — ${sv.vms} VM(s) running`,
      failed:     'FAILED — Offline',
      restarting: 'Restarting via OVM Agent...',
    };
    statEl.textContent = labels[sv.status] || 'Unknown';
    statEl.setAttribute('fill', colour);
  }

  if (roleEl) {
    roleEl.textContent = sv.status === 'active' ? 'Server Pool Master ★' : 'Master OFFLINE ✗';
    roleEl.setAttribute('fill', sv.status === 'active' ? '#6ee7b7' : '#f87171');
  }
}

// ─── HEARTBEAT SYSTEM ─────────────────────────────────────────────────────────
function setHbPacketVisible(show) {
  const p12 = $$('ovm-hb-packet-12');
  const p23 = $$('ovm-hb-packet-23');
  if (p12) p12.style.opacity = show ? '1' : '0';
  if (p23) p23.style.opacity = show ? '1' : '0';
}

function startHeartbeat() {
  if (ovmState.heartbeatRunning) return;
  ovmState.heartbeatRunning = true;
  setHbPacketVisible(true);

  const btn = $$('ovm-toggle-heartbeat');
  if (btn) { btn.innerHTML = '<i class="fa-solid fa-stop"></i> Stop Heartbeat Monitor'; btn.className = 'btn btn-outline-danger w-100'; }

  addLog('Heartbeat monitor started. Polling /OVS/.server_pool_hb every 2s.', 'success');

  ovmState.heartbeatInterval = setInterval(() => {
    ovmState.hbTick++;
    const s = ovmState.servers;

    // Pulse the heartbeat dots on active servers
    ['1','2','3'].forEach(i => {
      const dot = $$(`ovm-hb${i}`);
      const srvId = `server${i}`;
      if (!dot) return;
      if (ovmState.servers[srvId].status === 'active') {
        dot.style.opacity = (ovmState.hbTick % 2 === 0) ? '1' : '0';
      } else {
        dot.style.opacity = '0';
        dot.setAttribute('fill', '#ef4444');
      }
    });

    if (ovmState.hbTick % 5 === 0) {
      const up = Object.values(s).filter(sv => sv.status === 'active').map((_,i)=>`Server${i+1}`);
      addLog(`Heartbeat tick — Active nodes: ${Object.entries(s).filter(([,sv]) => sv.status === 'active').map(([k])=>k).join(', ')}`, 'info');
    }

    updateOvmTelemetry();
  }, 2000);

  updateOvmTelemetry();
}

function stopHeartbeat() {
  ovmState.heartbeatRunning = false;
  clearInterval(ovmState.heartbeatInterval);
  setHbPacketVisible(false);
  ['1','2','3'].forEach(i => { const d = $$(`ovm-hb${i}`); if (d) d.style.opacity = '0'; });
  const btn = $$('ovm-toggle-heartbeat');
  if (btn) { btn.innerHTML = '<i class="fa-solid fa-heartbeat"></i> Start Heartbeat Monitor'; btn.className = 'btn btn-oracle-success w-100'; }
  addLog('Heartbeat monitor stopped.', 'system');
  updateOvmTelemetry();
}

// ─── FAILOVER ENGINE ──────────────────────────────────────────────────────────
function failServer(srvId) {
  const sv = ovmState.servers[srvId];
  if (sv.status !== 'active') { addLog(`${srvId} is already offline.`, 'warning'); return; }

  const isMaster = sv.role === 'master';
  sv.status = 'failed';
  applyServerVisual(srvId);
  updateOvmTelemetry();

  addLog(`⚡ UNEXPECTED FAILURE: ${srvId} has gone offline (hardware/power/network).`, 'danger');

  if (isMaster) {
    ovmState.haActive = false;
    addLog('✗ MASTER FAILURE (§9.1.4): Server Pool Master is offline. HA is disrupted pending cluster re-election.', 'danger');
    addLog('Action required: Initiate cluster recovery or promote a member to Master role.', 'warning');
    updateOvmTelemetry();
    return;
  }

  // HA recovery: restart guests on available server
  const available = Object.entries(ovmState.servers).find(([k, s]) => k !== srvId && s.status === 'active');
  if (available) {
    const [targetId, targetSv] = available;
    addLog(`✓ HA (Scenario 3): OVM Agent detected heartbeat loss. Restarting ${sv.vms} VM(s) from ${srvId} on ${targetId}.`, 'warning');
    setTimeout(() => {
      targetSv.vms += sv.vms;
      applyServerVisual(targetId);
      addLog(`✓ RECOVERY COMPLETE: All ${sv.vms} guest(s) restarted on ${targetId}. Pool is degraded but serving.`, 'success');
      updateOvmTelemetry();
    }, 3000);
  } else {
    addLog('✗ SCENARIO 4: No available servers in pool. All guests remain powered off until a server recovers.', 'danger');
  }
}

function gracefulRestart(srvId) {
  const sv = ovmState.servers[srvId];
  if (sv.status !== 'active') { addLog(`${srvId} is not running.`, 'warning'); return; }

  sv.status = 'restarting';
  applyServerVisual(srvId);
  updateOvmTelemetry();
  addLog(`🔄 SCENARIO 1/2: Administrator initiated graceful restart of ${srvId}. HA will attempt live migration if possible and fallback to restart-if-needed.`, 'warning');

  const available = Object.entries(ovmState.servers).find(([k, s]) => k !== srvId && s.status === 'active');
  if (available) {
    const [targetId, targetSv] = available;
    addLog(`Migrating ${sv.vms} VM(s) to ${targetId} before restart...`, 'info');
    const savedVms = sv.vms;
    sv.vms = 0;

    setTimeout(() => {
      sv.status = 'active';
      sv.vms = savedVms;
      applyServerVisual(srvId);
      targetSv.vms -= savedVms;
      applyServerVisual(targetId);
      addLog(`✓ RESTART COMPLETE: ${srvId} is back online with ${savedVms} VMs reclaimed. Normal distribution restored.`, 'success');
      updateOvmTelemetry();
    }, 7000);
  } else {
    addLog('No available server for live migration. Guests will cold-restart after reboot.', 'warning');
    setTimeout(() => {
      sv.status = 'active';
      applyServerVisual(srvId);
      addLog(`✓ ${srvId} restarted. Guests auto-recovering.`, 'success');
      updateOvmTelemetry();
    }, 7000);
  }
}

function failMaster() {
  failServer('server1');
}

function failStorage() {
  if (!ovmState.storageOk) { addLog('Storage is already failed.', 'warning'); return; }
  ovmState.storageOk = false;

  // Grey out storage SVG text
  ['storage-iscsi-status', 'storage-nfs-status', 'storage-san-status'].forEach(id => {
    const el = $$(id);
    if (el) { el.textContent = 'FAILED — I/O Error'; el.setAttribute('fill', '#ef4444'); }
  });
  const sb = $$('storage-border');
  if (sb) sb.setAttribute('stroke', 'rgba(239,68,68,0.4)');

  addLog('⚡ SHARED STORAGE FAILURE: /OVS cluster root is inaccessible. Heartbeat file unreachable.', 'danger');
  addLog('HA is suspended — guest failover requires shared storage access for disk images.', 'danger');
  updateOvmTelemetry();
}

function restoreStorage() {
  if (ovmState.storageOk) { addLog('Storage is already healthy.', 'info'); return; }
  ovmState.storageOk = true;
  ovmState.haActive  = true;

  ['storage-iscsi-status', 'storage-nfs-status', 'storage-san-status'].forEach((id, i) => {
    const el = $$(id);
    if (el) {
      el.textContent = ['Mounted • Healthy', 'Cluster Root Active', 'High Throughput • OK'][i];
      el.setAttribute('fill', '#93c5fd');
    }
  });
  const sb = $$('storage-border');
  if (sb) sb.setAttribute('stroke', 'rgba(109,213,250,0.3)');

  addLog('✓ Shared storage restored. /OVS cluster root remounted. HA resuming.', 'success');
  updateOvmTelemetry();
}

function ovmReset() {
  stopHeartbeat();
  ovmState.servers.server1 = { status: 'active', role: 'master', vms: 3 };
  ovmState.servers.server2 = { status: 'active', role: 'member', vms: 2 };
  ovmState.servers.server3 = { status: 'active', role: 'member', vms: 2 };
  ovmState.storageOk = true;
  ovmState.haActive  = true;

  ['server1','server2','server3'].forEach(applyServerVisual);
  restoreStorage();
  updateOvmTelemetry();

  const con = $$('ovm-log-console');
  if (con) con.innerHTML = '<div class="log-line text-muted">[AGENT] Simulation reset. Server pool fully healthy.</div>';
}

// ─── INIT ─────────────────────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
  // Bind controls
  const bindings = {
    'ovm-toggle-heartbeat': () => ovmState.heartbeatRunning ? stopHeartbeat() : startHeartbeat(),
    'ovm-fail-server1':     () => failServer('server1'),
    'ovm-fail-server2':     () => failServer('server2'),
    'ovm-restart-server1':  () => gracefulRestart('server1'),
    'ovm-restart-server2':  () => gracefulRestart('server2'),
    'ovm-fail-master':      failMaster,
    'ovm-storage-fail':     failStorage,
    'ovm-storage-restore':  restoreStorage,
    'ovm-reset':            ovmReset,
    'ovm-print-btn':        () => window.print(),
  };

  Object.entries(bindings).forEach(([id, fn]) => {
    const el = $$(id);
    if (el) el.addEventListener('click', fn);
  });

  // Initial visual pass
  ['server1','server2','server3'].forEach(applyServerVisual);
  updateOvmTelemetry();
  addLog('Oracle VM HA Simulator ready. Click "Start Heartbeat Monitor" to begin.', 'system');
});
