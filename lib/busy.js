// How busy the processor is, 0 to 1, over about the last two seconds. os.loadavg() is always 0 on Windows, so this
// reads the cores' own counters, which every system has.
import os from 'node:os';

const read = () => os.cpus().reduce((a, { times: t }) => {
  const all = t.user + t.nice + t.sys + t.idle + t.irq;
  return { all: a.all + all, idle: a.idle + t.idle };
}, { all: 0, idle: 0 });

export function watchCpu() {
  let old = read();
  let now = 0;
  const timer = setInterval(() => {
    const r = read();
    if (r.all > old.all) now = 1 - (r.idle - old.idle) / (r.all - old.all);
    old = r;
  }, 2000);
  timer.unref();
  return { now: () => now, stop: () => clearInterval(timer) };
}
