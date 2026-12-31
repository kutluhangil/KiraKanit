"use client";

import { useEffect, useMemo, useRef } from "react";
import { DEFAULT_TURN, clamp, drawHome, layout, settle } from "@/lib/maket";
import { MOTION } from "@/lib/tokens";
import { prefersReducedMotion, useCanvas, useTheme } from "./useCanvas";

export const TURN_RANGE = [-80, 10] as const;

/** The home of a report. Rooms rise on load, the roof closes once the report is locked, dragging turns it. */
export function HomeModel({ rooms, isRoofClosed, label }: { rooms: string[]; isRoofClosed: boolean; label: string }) {
  const plan = useMemo(() => layout(rooms), [rooms]);
  const theme = useTheme();
  const turn = useRef(DEFAULT_TURN);
  const built = useRef(0);
  const roof = useRef(isRoofClosed ? 1 : 0);
  const drag = useRef<{ x: number; turn: number } | null>(null);
  const { ref, redraw } = useCanvas((ctx, w, h) =>
    drawHome(ctx, { x: 0, y: 0, w, h }, {
      plan,
      theme,
      turn: turn.current,
      rise: (i) => settle((built.current - i * MOTION.modelStaggerMs) / MOTION.modelRiseMs),
      roof: roof.current,
    })
  );

  useEffect(() => {
    const riseEnd = plan.length * MOTION.modelStaggerMs + MOTION.modelRiseMs;
    const from = roof.current;
    const to = isRoofClosed ? 1 : 0;
    if (prefersReducedMotion()) {
      built.current = riseEnd;
      roof.current = to;
      redraw();
      return;
    }
    const riseFrom = built.current;
    const start = performance.now();
    let frame = requestAnimationFrame(function tick(now) {
      const passed = Math.max(0, now - start);
      built.current = Math.min(riseEnd, riseFrom + passed);
      roof.current = from + (to - from) * settle(passed / MOTION.roofMs, 0.7);
      redraw();
      if (built.current < riseEnd || (from !== to && passed < MOTION.roofMs)) frame = requestAnimationFrame(tick);
    });
    return () => cancelAnimationFrame(frame);
  }, [plan, isRoofClosed, redraw]);

  return (
    <canvas
      ref={ref}
      className="home-model"
      role="img"
      aria-label={label}
      onPointerDown={(e) => {
        drag.current = { x: e.clientX, turn: turn.current };
        e.currentTarget.setPointerCapture(e.pointerId);
      }}
      onPointerMove={(e) => {
        if (!drag.current) return;
        turn.current = clamp(drag.current.turn - (e.clientX - drag.current.x) * 0.4, ...TURN_RANGE);
        redraw();
      }}
      onPointerUp={() => (drag.current = null)}
      onPointerCancel={() => (drag.current = null)}
    />
  );
}
