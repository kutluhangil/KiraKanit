import Link from "next/link";
import { ApprovalForm } from "@/components/ApprovalForm";
import { ReportModel, ReportStatus } from "@/components/ReportStatus";
import { APPROVAL } from "@/content/approval";
import { PATHS } from "@/content/site";
import { text } from "@/lib/labels";
import { demoReport, loadReport, type ReportView } from "@/lib/reportView";
import { pageLang, type Search } from "../../pageLang";

export const dynamic = "force-dynamic";

export default async function ApprovalPage({ params, searchParams }: { params: Promise<{ token: string }>; searchParams: Search }) {
  const { token } = await params;
  const lang = await pageLang(searchParams);
  const copy = APPROVAL[lang];
  const isDemo = token === "demo";
  const result = isDemo ? { report: demoReport(lang) } : loadReport(token, lang);

  if ("problem" in result) {
    const [title, body] = copy.problems[result.problem];
    return (
      <main className="sheet" lang={lang}>
        <h1>{title}</h1>
        <p className="lead">{body}</p>
        <Link className="btn btn-quiet" href={PATHS[lang].home}>
          {copy.home}
        </Link>
      </main>
    );
  }

  const { report } = result;
  return (
    <main className="report" lang={lang}>
      <ReportStatus initial={report.state}>
        <div className="report-top">
          <h1>{report.label}</h1>
          <p>{copy.subtitle(report.kind, report.date, report.version)}</p>
          <p className="muted">{report.address}</p>
          <ReportModel rooms={report.storedRooms} label={copy.model} />
          {isDemo && <p className="note">{copy.demo}</p>}
          {report.sentBy && report.state === "open" && <p className="note">{copy.sentBy(report.sentBy)}</p>}
        </div>

        <div className="report-body">
          <section className="card">
            <h2>{copy.rooms}</h2>
            {report.rooms.map((room) => (
              <Room key={room.id} room={room} copy={copy} />
            ))}
          </section>

          {report.meters.length > 0 && (
            <section className="card">
              <h2>{copy.meters}</h2>
              <Rows
                rows={report.meters.map((m) => ({
                  label: m.label,
                  value: m.subscriber ? `${m.value}, ${copy.subscriber.toLocaleLowerCase(lang)} ${m.subscriber}` : m.value,
                }))}
              />
            </section>
          )}
          {report.details.length > 0 && (
            <section className="card">
              <h2>{copy.details}</h2>
              <Rows rows={report.details} />
            </section>
          )}
          {report.people.length > 0 && (
            <section className="card">
              <h2>{copy.people}</h2>
              <Rows rows={report.people.map((p) => ({ label: p.role, value: p.name }))} />
            </section>
          )}
          {report.approvals.length > 0 && (
            <section className="card">
              <h2>{copy.history}</h2>
              {report.approvals.map((a) => (
                <div className="item" key={a.who + a.date}>
                  <div className="item-head">
                    <h3>{a.who}</h3>
                    <span className={`state ${a.isApproved ? "is-done" : "is-pending"}`}>{a.isApproved ? copy.approved : copy.objected}</span>
                  </div>
                  <p className="muted">
                    {a.date}, {a.email}, IP {a.ip}
                  </p>
                  {a.note && <p>{a.note}</p>}
                </div>
              ))}
            </section>
          )}

          <ApprovalForm token={token} lang={lang} isDemo={isDemo} />

          <section className="card">
            <h2>{copy.fingerprint}</h2>
            <p className="hash">{report.manifest}</p>
            <p className="muted">{copy.fingerprintBody}</p>
            <Link className="link" href={`/dogrula/${isDemo ? "demo" : report.manifest}?lang=${lang}`}>
              {copy.verify}
            </Link>
          </section>
          <p className="note">{text(lang, "legal_boundary")}</p>
        </div>
      </ReportStatus>
    </main>
  );
}

function Rows({ rows }: { rows: Array<{ label: string; value: string }> }) {
  return (
    <dl className="rows">
      {rows.map((row) => (
        <div key={row.label + row.value}>
          <dt>{row.label}</dt>
          <dd>{row.value}</dd>
        </div>
      ))}
    </dl>
  );
}

function Room({ room, copy }: { room: ReportView["rooms"][number]; copy: (typeof APPROVAL)["tr"] }) {
  return (
    <div className="item">
      <div className="item-head">
        <h3>{room.name}</h3>
        <span className="muted">{copy.photos(room.photoCount)}</span>
      </div>
      {room.media.length > 0 && (
        <div className="photos">
          {room.media.map((m) => (
            <figure key={m.id}>
              {m.url && m.isVideo && <video src={m.url} controls playsInline preload="metadata" aria-label={`${room.name}, ${m.step}`} />}
              {m.url && !m.isVideo && (
                <a href={m.url} target="_blank" rel="noreferrer" title={copy.original}>
                  {/* eslint-disable-next-line @next/next/no-img-element -- signed, private, short-lived */}
                  <img src={`${m.url}&w=1280`} srcSet={`${m.url}&w=480 480w, ${m.url}&w=1280 1280w`} sizes="(max-width: 700px) 50vw, 320px" loading="lazy" decoding="async" alt={`${room.name}, ${m.step}`} />
                  {m.damages.map(
                    (d, i) =>
                      d.circle && (
                        <span
                          key={i}
                          className="damage"
                          style={{ left: `${d.circle.x * 100}%`, top: `${d.circle.y * 100}%`, "--radius": d.circle.radius } as React.CSSProperties}
                        />
                      )
                  )}
                </a>
              )}
              <figcaption>
                {m.step} <span className="muted">{m.fingerprint}</span>
              </figcaption>
            </figure>
          ))}
        </div>
      )}
      {room.damages.length === 0 && <p className="muted">{copy.noDamage}</p>}
      <ul className="damages">
        {room.damages.map((d, i) => (
          <li key={i}>
            {d.text}
            {d.isKnown && <span className="state is-done">{copy.known}</span>}
          </li>
        ))}
      </ul>
    </div>
  );
}
