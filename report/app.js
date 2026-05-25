/**
 * app.js - High-Availability Cloud Simulator Engine
 * Manages VM state, traffic animation, telemetry, and portal mockup sync.
 */

'use strict';

// ─── STATE ───────────────────────────────────────────────────────────────────
const state = {
  vm1: { status: 'active' },   // 'active' | 'failed' | 'updating'
  vm2: { status: 'active' },
  trafficRunning: false,
  requestCount: 0,
  successCount: 0,
  packetIntervals: [],
};

// ─── DOM HELPERS ─────────────────────────────────────────────────────────────
const $ = (id) => document.getElementById(id);

// ─── CONSOLE LOG ─────────────────────────────────────────────────────────────
function addLog(msg, level = 'info') {
  const console = $('log-console');
  if (!console) return;
  const colors = { info: '#93c5fd', success: '#34d399', warning: '#fbbf24', danger: '#f87171', system: '#a78bfa' };
  const div = document.createElement('div');
  div.className = 'log-line';
  const ts = new Date().toLocaleTimeString();
  div.innerHTML = `<span style="color:${colors[level] || '#9ca3af'}">[${ts}] ${msg}</span>`;
  console.appendChild(div);
  console.scrollTop = console.scrollHeight;
}

// ─── TELEMETRY UPDATE ─────────────────────────────────────────────────────────
function updateTelemetry() {
  const activeCount = (state.vm1.status === 'active' ? 1 : 0) + (state.vm2.status === 'active' ? 1 : 0);
  const rate = state.requestCount > 0 ? Math.round((state.successCount / state.requestCount) * 100) : 100;

  const rateEl = $('success-rate');
  const statusEl = $('service-status');
  const nodesEl = $('active-nodes');

  if (rateEl) {
    rateEl.textContent = rate + '%';
    rateEl.className = 'metric-value ' + (rate === 100 ? 'text-success' : rate > 0 ? 'text-warning' : 'text-danger');
  }
  if (statusEl) {
    if (activeCount === 2) { statusEl.textContent = 'Available'; statusEl.className = 'metric-value text-success'; }
    else if (activeCount === 1) { statusEl.textContent = 'Degraded'; statusEl.className = 'metric-value text-warning'; }
    else { statusEl.textContent = 'Unavailable'; statusEl.className = 'metric-value text-danger'; }
  }
  if (nodesEl) nodesEl.textContent = `${activeCount} / 2`;
}

// ─── SVG VISUAL STATE ─────────────────────────────────────────────────────────
function applyVmVisual(vmId) {
  const s = state[vmId];
  const nodeEl = $(vmId + '-node');
  const rectEl = $(vmId + '-rect');
  const statusText = $(vmId + '-status-text');
  const iconDiv = nodeEl ? nodeEl.querySelector('.vm-icon') : null;

  if (!nodeEl) return;

  nodeEl.className = 'vm-node ' + s.status;

  if (s.status === 'active') {
    if (rectEl) { rectEl.setAttribute('stroke', '#22c55e'); rectEl.setAttribute('fill', '#141f18'); }
    if (statusText) { statusText.textContent = vmId === 'vm1' ? 'Online (10.0.1.4)' : 'Online (10.0.1.5)'; statusText.setAttribute('fill', '#22c55e'); }
    if (iconDiv) iconDiv.style.color = '#22c55e';
  } else if (s.status === 'failed') {
    if (rectEl) { rectEl.setAttribute('stroke', '#ef4444'); rectEl.setAttribute('fill', '#221415'); }
    if (statusText) { statusText.textContent = 'FAILED — Offline'; statusText.setAttribute('fill', '#ef4444'); }
    if (iconDiv) iconDiv.style.color = '#ef4444';
  } else if (s.status === 'updating') {
    if (rectEl) { rectEl.setAttribute('stroke', '#f59e0b'); rectEl.setAttribute('fill', '#221d12'); }
    if (statusText) { statusText.textContent = 'Updating — Rebooting...'; statusText.setAttribute('fill', '#f59e0b'); }
    if (iconDiv) iconDiv.style.color = '#f59e0b';
  }

  // Sync Azure Portal badge
  const portalBadge = $('portal-' + vmId + '-status');
  const awsBadge = $('aws-' + vmId + '-status');
  if (portalBadge) {
    portalBadge.textContent = s.status === 'active' ? 'Running' : s.status === 'failed' ? 'Stopped' : 'Updating';
    portalBadge.className = 'badge ' + (s.status === 'active' ? 'badge-success' : 'badge-danger');
  }
  if (awsBadge) {
    awsBadge.textContent = s.status === 'active' ? 'running' : s.status === 'failed' ? 'stopped' : 'rebooting';
    awsBadge.className = 'aws-badge ' + (s.status === 'active' ? 'aws-badge-success' : 'aws-badge-danger');
  }
}

// ─── PACKET ANIMATION ─────────────────────────────────────────────────────────
function setPacketActive(id, active) {
  const el = $(id);
  if (!el) return;
  el.style.opacity = active ? '1' : '0';
}

function setPathActive(id, active) {
  const el = $(id);
  if (!el) return;
  if (active) el.classList.add('active-flow');
  else el.classList.remove('active-flow');
}

function updateTrafficVisuals() {
  if (!state.trafficRunning) {
    ['packet-user-to-lb', 'packet-lb-to-vm1', 'packet-lb-to-vm2'].forEach(id => setPacketActive(id, false));
    ['lb-to-vm1-path', 'lb-to-vm2-path', 'user-to-lb-path'].forEach(id => setPathActive(id, false));
    return;
  }

  const vm1Active = state.vm1.status === 'active';
  const vm2Active = state.vm2.status === 'active';
  const anyActive = vm1Active || vm2Active;

  setPacketActive('packet-user-to-lb', anyActive);
  setPathActive('user-to-lb-path', anyActive);
  setPathActive('lb-to-vm1-path', vm1Active);
  setPathActive('lb-to-vm2-path', vm2Active);
  setPacketActive('packet-lb-to-vm1', vm1Active);
  setPacketActive('packet-lb-to-vm2', vm2Active);
}

// ─── TRAFFIC SIMULATION ───────────────────────────────────────────────────────
function startTraffic() {
  if (state.trafficRunning) return;
  state.trafficRunning = true;
  updateTrafficVisuals();

  const btn = $('toggle-traffic');
  if (btn) btn.innerHTML = '<i class="fa-solid fa-stop"></i> Stop Traffic Flow';
  if (btn) btn.className = 'btn btn-outline-danger w-100';
  addLog('Traffic generator started. Sending HTTP requests to Load Balancer.', 'success');

  const interval = setInterval(() => {
    if (!state.trafficRunning) { clearInterval(interval); return; }

    const vm1Up = state.vm1.status === 'active';
    const vm2Up = state.vm2.status === 'active';
    state.requestCount++;

    if (vm1Up || vm2Up) {
      state.successCount++;
      const target = vm1Up && vm2Up ? (state.requestCount % 2 === 0 ? 'my-vm1' : 'my-vm2') : (vm1Up ? 'my-vm1' : 'my-vm2');
      if (state.requestCount % 8 === 0) addLog(`GET / → LB → ${target} → 200 OK`, 'success');
    } else {
      if (state.requestCount % 5 === 0) addLog('ERROR: No healthy backend — LB returning 503 Service Unavailable', 'danger');
    }
    updateTelemetry();
  }, 800);
  state.packetIntervals.push(interval);
}

function stopTraffic() {
  state.trafficRunning = false;
  state.packetIntervals.forEach(clearInterval);
  state.packetIntervals = [];
  updateTrafficVisuals();
  const btn = $('toggle-traffic');
  if (btn) btn.innerHTML = '<i class="fa-solid fa-play"></i> Start Traffic Flow';
  if (btn) btn.className = 'btn btn-success w-100';
  addLog('Traffic generator stopped.', 'system');
}

// ─── FAULT SIMULATION ─────────────────────────────────────────────────────────
function failFaultDomain(fd) {
  const vmId = fd === 0 ? 'vm1' : 'vm2';
  const other = fd === 0 ? 'vm2' : 'vm1';
  const s = state[vmId];

  if (s.status === 'failed') {
    addLog(`Rack FD${fd} already failed.`, 'warning'); return;
  }
  s.status = 'failed';
  applyVmVisual(vmId);
  updateTrafficVisuals();
  updateTelemetry();
  addLog(`⚠ RACK FAILURE: Fault Domain ${fd} power loss detected. ${vmId.toUpperCase()} is offline.`, 'danger');

  if (state[other].status === 'active') {
    addLog(`✓ HA RESPONSE: Load Balancer health probe failed for ${vmId.toUpperCase()}. Rerouting 100% traffic to ${other.toUpperCase()} (FD${fd === 0 ? 1 : 0}).`, 'warning');
  } else {
    addLog('✗ CRITICAL: Both VMs offline. Service unavailable.', 'danger');
  }
}

function simulateUpdateDomain(ud) {
  const vmId = ud === 0 ? 'vm1' : 'vm2';
  const s = state[vmId];

  if (s.status !== 'active') {
    addLog(`${vmId.toUpperCase()} is not running — cannot apply update.`, 'warning'); return;
  }
  s.status = 'updating';
  applyVmVisual(vmId);
  updateTrafficVisuals();
  addLog(`🔄 AZURE UPDATE: Maintenance scheduled for Update Domain ${ud}. ${vmId.toUpperCase()} is rebooting.`, 'warning');
  addLog(`Azure ensures only one UD is rebooted at a time. ${ud === 0 ? 'VM2' : 'VM1'} (UD${ud === 0 ? 1 : 0}) remains active.`, 'info');

  setTimeout(() => {
    s.status = 'active';
    applyVmVisual(vmId);
    updateTrafficVisuals();
    updateTelemetry();
    addLog(`✓ UPDATE COMPLETE: ${vmId.toUpperCase()} is back online. Resuming normal traffic distribution.`, 'success');
  }, 6000);
}

function toggleVm(vmId) {
  const s = state[vmId];
  const other = vmId === 'vm1' ? 'vm2' : 'vm1';
  if (s.status === 'active') {
    s.status = 'failed';
    addLog(`Admin stopped ${vmId.toUpperCase()} manually. LB removing from backend pool.`, 'warning');
    if (state[other].status === 'active') {
      addLog(`✓ ${other.toUpperCase()} continues serving all traffic. SLA maintained.`, 'success');
    }
  } else if (s.status === 'failed') {
    s.status = 'active';
    addLog(`Admin restarted ${vmId.toUpperCase()}. LB health probe succeeded. Adding back to pool.`, 'success');
  } else {
    addLog(`${vmId.toUpperCase()} is currently updating. Please wait.`, 'warning');
    return;
  }
  applyVmVisual(vmId);
  updateTrafficVisuals();
  updateTelemetry();
}

function resetSimulation() {
  stopTraffic();
  state.vm1.status = 'active';
  state.vm2.status = 'active';
  state.requestCount = 0;
  state.successCount = 0;
  applyVmVisual('vm1');
  applyVmVisual('vm2');
  updateTelemetry();
  updateTrafficVisuals();
  const log = $('log-console');
  if (log) log.innerHTML = '<div class="log-line text-muted">[SYSTEM] Simulation reset. All nodes healthy.</div>';
}

// ─── CONSOLE TABS ─────────────────────────────────────────────────────────────
function initConsoleTabs() {
  document.querySelectorAll('.console-tab-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      const tab = btn.dataset.tab;
      document.querySelectorAll('.console-tab-btn').forEach(b => b.classList.remove('active'));
      document.querySelectorAll('.console-content').forEach(c => c.classList.remove('active'));
      btn.classList.add('active');
      const target = $(tab);
      if (target) target.classList.add('active');
    });
  });
}

// ─── CODE TABS ────────────────────────────────────────────────────────────────
function initCodeTabs() {
  document.querySelectorAll('.code-tab-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      const code = btn.dataset.code;
      document.querySelectorAll('.code-tab-btn').forEach(b => b.classList.remove('active'));
      document.querySelectorAll('.code-block').forEach(c => c.classList.remove('active'));
      btn.classList.add('active');
      const target = $(code + '-code');
      if (target) target.classList.add('active');
    });
  });
}

// ─── COPY CODE ────────────────────────────────────────────────────────────────
function initCopyCode() {
  const btn = $('copy-code-btn');
  if (!btn) return;
  btn.addEventListener('click', () => {
    const activeBlock = document.querySelector('.code-block.active');
    if (activeBlock) {
      navigator.clipboard.writeText(activeBlock.innerText).then(() => {
        btn.innerHTML = '<i class="fa-solid fa-check"></i> Copied!';
        setTimeout(() => { btn.innerHTML = '<i class="fa-solid fa-copy"></i> Copy Code'; }, 2000);
      });
    }
  });
}

// ─── NAV LINK ACTIVE STATE ────────────────────────────────────────────────────
function initNavLinks() {
  document.querySelectorAll('.nav-link').forEach(link => {
    link.addEventListener('click', () => {
      document.querySelectorAll('.nav-link').forEach(l => l.classList.remove('active'));
      link.classList.add('active');
    });
  });
}

// ─── PRINT BUTTON ─────────────────────────────────────────────────────────────
function initPrintBtn() {
  const btn = $('print-btn');
  if (btn) btn.addEventListener('click', () => window.print());
}

// ─── BIND CONTROLS ────────────────────────────────────────────────────────────
function initControls() {
  const toggleTrafficBtn = $('toggle-traffic');
  if (toggleTrafficBtn) toggleTrafficBtn.addEventListener('click', () => {
    state.trafficRunning ? stopTraffic() : startTraffic();
  });

  const failFd0Btn = $('fail-fd0');
  if (failFd0Btn) failFd0Btn.addEventListener('click', () => failFaultDomain(0));

  const failFd1Btn = $('fail-fd1');
  if (failFd1Btn) failFd1Btn.addEventListener('click', () => failFaultDomain(1));

  const updateUd0Btn = $('update-ud0');
  if (updateUd0Btn) updateUd0Btn.addEventListener('click', () => simulateUpdateDomain(0));

  const updateUd1Btn = $('update-ud1');
  if (updateUd1Btn) updateUd1Btn.addEventListener('click', () => simulateUpdateDomain(1));

  const toggleVm1Btn = $('toggle-vm1');
  if (toggleVm1Btn) toggleVm1Btn.addEventListener('click', () => toggleVm('vm1'));

  const toggleVm2Btn = $('toggle-vm2');
  if (toggleVm2Btn) toggleVm2Btn.addEventListener('click', () => toggleVm('vm2'));

  const resetBtn = $('reset-sim');
  if (resetBtn) resetBtn.addEventListener('click', resetSimulation);
}

// ─── INIT ─────────────────────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
  initControls();
  initConsoleTabs();
  initCodeTabs();
  initCopyCode();
  initNavLinks();
  initPrintBtn();

  // Initial visual pass
  applyVmVisual('vm1');
  applyVmVisual('vm2');
  updateTelemetry();

  addLog('Azure HA Simulator ready. Click "Start Traffic Flow" to begin.', 'system');
});
