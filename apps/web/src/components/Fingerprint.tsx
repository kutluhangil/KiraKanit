"use client";

import { useEffect, useState } from "react";

interface FingerprintProps {
  copy: { title: string; body: string; field: string; unit: string; original: string; match: string; differs: string; result: string; qr: string };
  /** SHA-256 of the original reading, computed on the server. */
  originalHash: string;
}

export function Fingerprint({ copy, originalHash }: FingerprintProps) {
  const [value, setValue] = useState(copy.original);
  const [hash, setHash] = useState(originalHash);

  useEffect(() => {
    let isCurrent = true;
    crypto.subtle?.digest("SHA-256", new TextEncoder().encode(value)).then((bytes) => {
      if (isCurrent) setHash(Array.from(new Uint8Array(bytes), (b) => b.toString(16).padStart(2, "0")).join(""));
    });
    return () => {
      isCurrent = false;
    };
  }, [value]);

  const isSame = hash === originalHash;
  return (
    <section className="fingerprint" aria-labelledby="fingerprint-title">
      <div>
        <h2 id="fingerprint-title">{copy.title}</h2>
        <p>{copy.body}</p>
        <p className="muted">{copy.qr}</p>
      </div>
      <div className="card meter">
        <label htmlFor="meter">{copy.field}</label>
        <div className="meter-row">
          <input
            id="meter"
            inputMode="numeric"
            autoComplete="off"
            maxLength={6}
            value={value}
            onChange={(e) => setValue(e.target.value.replace(/\D/g, ""))}
          />
          <span>{copy.unit}</span>
        </div>
        <p className={`state ${isSame ? "is-done" : "is-pending"}`} aria-live="polite">
          {isSame ? copy.match : copy.differs}
        </p>
        <p className="hash" aria-label={copy.result}>
          {Array.from(hash).map((char, i) => (
            <span key={i} className={char === originalHash[i] ? undefined : "is-changed"}>
              {char}
            </span>
          ))}
        </p>
      </div>
    </section>
  );
}
