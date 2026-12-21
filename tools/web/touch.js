// The engine owns menu touches. During raids, capture each thumb separately
// and deliver absolute canvas coordinates together on the next physics tick.
(function installTouchInput(canvas) {
    if (!canvas || !window.PointerEvent) return;
    canvas.style.touchAction = 'none';
    let enabled = false;
    const active = new Set();
    const queue = [];
    function send(kind, event) {
        const rect = canvas.getBoundingClientRect();
        if (!rect.width || !rect.height) return;
        queue.push([kind, event.pointerId, (event.clientX - rect.left) / rect.width,
            (event.clientY - rect.top) / rect.height, event.timeStamp]);
    }
    canvas.addEventListener('pointerdown', e => {
        if (!enabled || e.pointerType !== 'touch') return;
        active.add(e.pointerId);
        send('down', e);
        if (canvas.hasPointerCapture && !canvas.hasPointerCapture(e.pointerId)) {
            try { canvas.setPointerCapture(e.pointerId); } catch (_) { /* implicit capture */ }
        }
    });
    canvas.addEventListener('pointermove', e => {
        if (active.has(e.pointerId)) send('move', e);
    });
    for (const type of ['pointerup', 'pointercancel', 'lostpointercapture']) {
        canvas.addEventListener(type, e => {
            if (active.delete(e.pointerId)) send(type === 'pointerup' ? 'up' : 'cancel', e);
        });
    }
    // Mobile browsers may suspend the page without a final pointerup.
    function cancelActive() {
        for (const row of queue) active.add(row[1]);
        queue.length = 0;
        for (const id of active) queue.push(['cancel', id, 0, 0]);
        active.clear();
    }
    window.addEventListener('blur', cancelActive);
    window.addEventListener('pagehide', cancelActive);
    window.oakwoodTouches = {
        touchscreen: navigator.maxTouchPoints > 0,
        enable(value) {
            active.clear();
            queue.length = 0;
            enabled = value;
        },
        drain() {
            if (!queue.length) return '';
            const batch = JSON.stringify(queue);
            queue.length = 0;
            return batch;
        }
    };
})(document.getElementById('canvas'));
