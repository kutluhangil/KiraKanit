"use client";

import { useState } from "react";

interface ApprovalClientProps {
  token: string;
  initialStatus: "draft" | "sent" | "approved" | "disputed" | "locked";
  manifestSha256: string;
  isDemo: boolean;
}

export function ApprovalClient({
  token,
  initialStatus,
  manifestSha256,
  isDemo,
}: ApprovalClientProps) {
  const [status, setStatus] = useState(initialStatus);
  const [email, setEmail] = useState("");
  const [otpSent, setOtpSent] = useState(false);
  const [otp, setOtp] = useState("");
  const [decision, setDecision] = useState<"approved" | "disputed">("approved");
  const [disputeNote, setDisputeNote] = useState("");
  const [message, setMessage] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  async function requestOtp() {
    if (!email.includes("@")) {
      setMessage("Lütfen geçerli bir e-posta adresi girin.");
      return;
    }
    setSubmitting(true);
    setMessage(null);
    try {
      if (isDemo) {
        setOtpSent(true);
        setMessage("Örnek mod: doğrulama kodu olarak 123456 girebilirsiniz.");
        return;
      }
      const res = await fetch("/api/otp", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ token, email }),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error ?? "Kod gönderilemedi.");
      setOtpSent(true);
      setMessage("Tek kullanımlık doğrulama kodu e-postanıza gönderildi (10 dk geçerli).");
    } catch (err) {
      setMessage(err instanceof Error ? err.message : "Bir hata oluştu.");
    } finally {
      setSubmitting(false);
    }
  }

  async function submitDecision() {
    if (otp.trim().length < 6) {
      setMessage("6 haneli doğrulama kodunu girin.");
      return;
    }
    if (decision === "disputed" && disputeNote.trim().length < 3) {
      setMessage("İtiraz için kısa bir açıklama yazın.");
      return;
    }
    setSubmitting(true);
    setMessage(null);
    try {
      if (isDemo) {
        setStatus(decision === "approved" ? "locked" : "disputed");
        setMessage(
          decision === "approved"
            ? "Örnek tutanak onaylandı ve kilitlendi. Bu sürüm artık değiştirilemez."
            : "Örnek itiraz notunuz kaydedildi."
        );
        return;
      }
      const res = await fetch("/api/approve", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ token, email, otp, decision, note: disputeNote }),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error ?? "Onay kaydedilemedi.");
      setStatus(json.status);
      setMessage(
        json.status === "locked"
          ? "Tutanak onaylandı ve kilitlendi."
          : "İtiraz notunuz tutanağa işlendi."
      );
    } catch (err) {
      setMessage(err instanceof Error ? err.message : "Bir hata oluştu.");
    } finally {
      setSubmitting(false);
    }
  }

  if (status === "locked") {
    return (
      <section className="card">
        <span className="pill pill-navy">Kilitli · Onaylandı</span>
        <h2 style={{ fontSize: 22, marginTop: 12 }}>Bu tutanak iki tarafça onaylandı</h2>
        <p style={{ color: "var(--muted)" }}>
          Onaylanan sürüm değiştirilemez. Herhangi bir düzeltme yalnızca yeni bir sürüm (v+1)
          oluşturularak kaydedilebilir.
        </p>
        <p className="mono" style={{ color: "var(--muted)" }}>
          Manifest SHA-256: {manifestSha256}
        </p>
        {message && <p style={{ fontWeight: 600, color: "var(--primary)" }}>{message}</p>}
      </section>
    );
  }

  return (
    <section className="card">
      <span className="pill pill-pending">Onayınız bekleniyor</span>
      <h2 style={{ fontSize: 22, marginTop: 12 }}>E-posta doğrulamalı onay</h2>
      <p style={{ color: "var(--muted)", fontSize: 14 }}>
        Onay kaydında yalnız doğrulanan e-posta adresiniz, sunucu zamanı, IP adresinizin ilk iki
        okteti ve tutanak parmak izi saklanır.
      </p>

      <div style={{ display: "grid", gap: 12, marginTop: 16 }}>
        <label style={{ display: "grid", gap: 4, fontSize: 14, fontWeight: 600 }}>
          E-posta adresiniz
          <input
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="ornek@eposta.com"
            style={{
              minHeight: 44,
              padding: "0 12px",
              borderRadius: 12,
              border: "1.5px solid #c2cad6",
              fontSize: 15,
            }}
          />
        </label>

        {!otpSent ? (
          <button
            type="button"
            className="btn btn-primary"
            disabled={submitting}
            onClick={requestOtp}
          >
            Tek kullanımlık doğrulama kodu gönder
          </button>
        ) : (
          <>
            <label style={{ display: "grid", gap: 4, fontSize: 14, fontWeight: 600 }}>
              6 haneli doğrulama kodu
              <input
                type="text"
                inputMode="numeric"
                maxLength={6}
                value={otp}
                onChange={(e) => setOtp(e.target.value)}
                placeholder="123456"
                style={{
                  minHeight: 44,
                  padding: "0 12px",
                  borderRadius: 12,
                  border: "1.5px solid #c2cad6",
                  fontSize: 16,
                  letterSpacing: "0.2em",
                }}
              />
            </label>

            <div style={{ display: "flex", gap: 10 }}>
              <button
                type="button"
                className={`btn ${decision === "approved" ? "btn-primary" : "btn-outline"}`}
                onClick={() => setDecision("approved")}
                style={{ flex: 1 }}
              >
                Onaylıyorum
              </button>
              <button
                type="button"
                className={`btn ${decision === "disputed" ? "btn-primary" : "btn-outline"}`}
                onClick={() => setDecision("disputed")}
                style={{ flex: 1 }}
              >
                İtirazım var
              </button>
            </div>

            {decision === "disputed" && (
              <label style={{ display: "grid", gap: 4, fontSize: 14, fontWeight: 600 }}>
                İtiraz notunuz
                <textarea
                  rows={3}
                  value={disputeNote}
                  onChange={(e) => setDisputeNote(e.target.value)}
                  placeholder="Katılmadığınız oda veya hasar maddesini kısaca belirtin."
                  style={{
                    padding: 12,
                    borderRadius: 12,
                    border: "1.5px solid #c2cad6",
                    fontSize: 14,
                  }}
                />
              </label>
            )}

            <button
              type="button"
              className="btn btn-primary"
              disabled={submitting}
              onClick={submitDecision}
            >
              {decision === "approved" ? "Tutanağı onayla ve kilitle" : "İtiraz kaydını gönder"}
            </button>

            <div style={{ display: "flex", gap: 10 }}>
              <button
                type="button"
                className="btn btn-outline"
                disabled={submitting}
                onClick={requestOtp}
                style={{ flex: 1 }}
              >
                Kodu tekrar gönder
              </button>
              <button
                type="button"
                className="btn btn-outline"
                disabled={submitting}
                onClick={() => {
                  setOtpSent(false);
                  setOtp("");
                  setMessage(null);
                }}
                style={{ flex: 1 }}
              >
                E-postayı değiştir
              </button>
            </div>
          </>
        )}

        {message && (
          <p style={{ margin: 0, fontSize: 14, fontWeight: 600, color: "var(--pending-text)" }}>
            {message}
          </p>
        )}
      </div>
    </section>
  );
}
