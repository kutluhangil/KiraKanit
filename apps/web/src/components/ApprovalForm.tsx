"use client";

import { useEffect, useRef, useState } from "react";
import { APPROVAL } from "@/content/approval";
import type { Lang } from "@/lib/lang";
import { useReportStatus } from "./ReportStatus";
import { prefersReducedMotion } from "./useCanvas";

type Decision = "approved" | "disputed";
const isEmail = (value: string) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim());

export function ApprovalForm({ token, lang, isDemo }: { token: string; lang: Lang; isDemo: boolean }) {
  const copy = APPROVAL[lang];
  const { state, setState } = useReportStatus();
  const [decision, setDecision] = useState<Decision>("approved");
  const [note, setNote] = useState("");
  const [email, setEmail] = useState("");
  const [code, setCode] = useState("");
  const [isCodeSent, setCodeSent] = useState(false);
  const [isWorking, setWorking] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const result = useRef<HTMLHeadingElement>(null);
  const hasAnswered = useRef(false);

  useEffect(() => {
    if (state === "open" || !hasAnswered.current) return;
    result.current?.focus({ preventScroll: true });
    // Approving is seen where it happens: the roof of the model at the top.
    if (state === "locked") scrollTo({ top: 0, behavior: prefersReducedMotion() ? "auto" : "smooth" });
  }, [state]);

  async function send(path: string, body: object): Promise<{ status?: string } | null> {
    setWorking(true);
    setError(null);
    try {
      const response = await fetch(path, {
        method: "POST",
        headers: { "content-type": "application/json", "accept-language": lang },
        body: JSON.stringify(body),
      });
      const json = (await response.json()) as { error?: string; status?: string };
      if (response.ok) return json;
      setError(json.error ?? copy.offline);
    } catch {
      setError(copy.offline);
    } finally {
      setWorking(false);
    }
    return null;
  }

  async function requestCode() {
    if (!isEmail(email)) return setError(copy.needEmail);
    setError(null);
    if (isDemo || (await send("/api/otp", { token, email }))) setCodeSent(true);
  }

  async function answer() {
    if (decision === "disputed" && note.trim().length < 3) return setError(copy.needNote);
    if (!/^\d{6}$/.test(code)) return setError(copy.needCode);
    if (isDemo && code !== "123456") return setError(copy.wrongDemoCode);
    const reply = isDemo ? { status: decision === "approved" ? "locked" : "disputed" } : await send("/api/approve", { token, email, otp: code, decision, note });
    if (!reply) return;
    hasAnswered.current = true;
    setState(reply.status === "locked" ? "locked" : "disputed");
  }

  if (state !== "open") {
    return (
      <section className="card" aria-live="polite">
        <h2 ref={result} tabIndex={-1}>
          {state === "locked" ? copy.lockedTitle : copy.objectedTitle}
        </h2>
        <p>{state === "locked" ? copy.lockedBody : copy.objectedBody}</p>
      </section>
    );
  }

  return (
    <form
      className="card answer"
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        void (isCodeSent ? answer() : requestCode());
      }}
    >
      <h2>{copy.formTitle}</h2>
      <p className="muted">{copy.formBody}</p>

      <fieldset className="choices">
        <legend className="sr-only">{copy.formTitle}</legend>
        {(
          [
            ["approved", copy.approve, copy.approveBody],
            ["disputed", copy.object, copy.objectBody],
          ] as const
        ).map(([value, title, body]) => (
          <label key={value} className="choice">
            <input type="radio" name="decision" value={value} checked={decision === value} onChange={() => setDecision(value)} />
            <span>
              <strong>{title}</strong>
              <span className="muted">{body}</span>
            </span>
          </label>
        ))}
      </fieldset>

      {decision === "disputed" && (
        <label className="field">
          {copy.note}
          <textarea rows={3} maxLength={1000} value={note} onChange={(e) => setNote(e.target.value)} placeholder={copy.notePlaceholder} />
        </label>
      )}

      {!isCodeSent ? (
        <label className="field">
          {copy.email}
          <input type="email" autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} />
        </label>
      ) : (
        <label className="field">
          {copy.code}
          <input
            className="code"
            inputMode="numeric"
            autoComplete="one-time-code"
            maxLength={6}
            autoFocus
            value={code}
            onChange={(e) => setCode(e.target.value.replace(/\D/g, ""))}
          />
          <span className="muted">{isDemo ? copy.codeDemo : copy.codeSent(email.trim())}</span>
        </label>
      )}

      <p className="error" role="alert">
        {error}
      </p>

      <button type="submit" className="btn btn-action" disabled={isWorking}>
        {isWorking ? copy.working : !isCodeSent ? copy.sendCode : decision === "approved" ? copy.submitApprove : copy.submitObject}
      </button>
      {isCodeSent && (
        <div className="row">
          <button type="button" className="btn btn-quiet" disabled={isWorking} onClick={requestCode}>
            {copy.resend}
          </button>
          <button
            type="button"
            className="btn btn-quiet"
            disabled={isWorking}
            onClick={() => {
              setCodeSent(false);
              setCode("");
              setError(null);
            }}
          >
            {copy.changeEmail}
          </button>
        </div>
      )}
    </form>
  );
}
