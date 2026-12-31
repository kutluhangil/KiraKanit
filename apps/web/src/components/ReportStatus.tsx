"use client";

import { createContext, useContext, useState } from "react";
import type { ReportState } from "@/lib/reportView";
import { HomeModel } from "./HomeModel";

const Status = createContext<{ state: ReportState; setState: (state: ReportState) => void } | null>(null);

export function useReportStatus() {
  const status = useContext(Status);
  if (!status) throw new Error("useReportStatus needs a ReportStatus parent");
  return status;
}

/** Shares the answer with the model at the top of the page, so approving closes its roof. */
export function ReportStatus({ initial, children }: { initial: ReportState; children: React.ReactNode }) {
  const [state, setState] = useState(initial);
  return <Status value={{ state, setState }}>{children}</Status>;
}

export function ReportModel({ rooms, label }: { rooms: string[]; label: string }) {
  return <HomeModel rooms={rooms} isRoofClosed={useReportStatus().state === "locked"} label={label} />;
}
