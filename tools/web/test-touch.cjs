// Exercise the production browser adapter with interleaved pointer streams.
// Pipe the batches to the physics test to check the resulting player motion.
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const handlers = {};
const captures = new Set();
const canvas = {
    style: {},
    addEventListener(type, fn) { handlers[type] = fn; },
    getBoundingClientRect() { return { left: 24, top: 6, width: 800, height: 360 }; },
    hasPointerCapture(id) { return captures.has(id); },
    setPointerCapture(id) { captures.add(id); }
};
const window = { PointerEvent: true, addEventListener(type, fn) { handlers[type] = fn; } };
vm.runInNewContext(fs.readFileSync(__dirname + '/touch.js', 'utf8'), {
    window, document: { getElementById: () => canvas }, navigator: { maxTouchPoints: 5 }
});
const input = window.oakwoodTouches;
const emit = (type, pointerId, x, y, timeStamp = 0) => handlers[type]({
    pointerId, pointerType: 'touch', clientX: 24 + x * 800, clientY: 6 + y * 360, timeStamp
});
emit('pointerdown', 15, .2, .6);
assert.equal(input.drain(), '');
const batches = [];
for (const reverse of [false, true]) {
    input.enable(true);
    const start = [[103, .16, .65], [95, .64, .42]];
    for (const p of reverse ? start.reverse() : start) emit('pointerdown', ...p);
    assert(captures.has(103) && captures.has(95));
    emit('pointermove', 103, .16, .47);
    batches.push(input.drain());
    for (let i = 1; i <= 16; i++) {
        emit('pointermove', 95, .64 + i * .005, .42 - i * .002);
        if (i % 2) emit('pointermove', 103, .16, .465);
        batches.push(input.drain());
    }
    emit('pointerup', reverse ? 103 : 95, .2, .4);
    emit('pointermove', 95, .74, .37);
    batches.push(input.drain());
    emit('lostpointercapture', reverse ? 95 : 103, .3, .4);
    batches.push(input.drain());
    input.enable(false);
}
// Keep steering while three separate right-thumb pointer IDs arrive.
// A cancellation cannot count as the first half of a dive.
input.enable(true);
emit('pointerdown', 201, .16, .65);
emit('pointermove', 201, .16, .47);
for (const id of [202, 203, 204]) {
    emit('pointerdown', id, .565, .39);
    emit(id === 202 ? 'pointercancel' : 'pointerup', id, .565, .39);
    emit('lostpointercapture', id, .565, .39);
    batches.push(input.drain());
}
emit('pointerup', 201, .16, .47);
batches.push(input.drain());
emit('pointerdown', 8, .5, .5, 123);
emit('pointerdown', 9, .6, .5, 125);
emit('pointermove', 8, .6, .5, 145);
assert.deepEqual(JSON.parse(input.drain()).map(row=>row[4]), [123,125,145]);
emit('pointerup', 9, .6, .5, 162);
handlers.blur();
handlers.pagehide();
assert.deepEqual(JSON.parse(input.drain()), [['cancel',8,0,0],['cancel',9,0,0]]);
emit('pointermove', 8, .9, .6, 185);
assert.equal(input.drain(), '');
console.log(JSON.stringify(batches));
