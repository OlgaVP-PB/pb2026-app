// The conference is over and the backend is gone. What remains at this address
// is a thank-you page: no database, no network calls, nothing to maintain.
import { useEffect } from "react";

const css = `
  @import url('https://fonts.googleapis.com/css2?family=Lato:ital,wght@0,400;0,700;0,900;1,400&family=Lora:wght@400;500;600&display=swap');

  :root {
    --teal: #045C64;
    --lime: #A7C947;
    --grape: #491F53;
    --bg: #f4f6f4;
    --card: #ffffff;
    --text: #192832;
    --text-2: #46545b;
    --dim: #7a878e;
    --line: #e3e8e6;
  }

  * { box-sizing: border-box; -webkit-text-size-adjust: 100%; }

  body {
    margin: 0;
    background: var(--bg);
    color: var(--text);
    font-family: 'Lato', Helvetica, Arial, sans-serif;
    line-height: 1.55;
  }

  .wrap { max-width: 680px; margin: 0 auto; padding: 0 16px 56px; }

  .hero {
    position: relative; margin-top: 16px; border-radius: 16px; overflow: hidden;
    box-shadow: 0 2px 16px rgba(25,40,50,0.10);
  }
  .hero img.bg { display: block; width: 100%; height: auto; }
  .hero-shade {
    position: absolute; inset: 0;
    background: linear-gradient(180deg, rgba(3,42,46,0.10) 0%, rgba(3,42,46,0.78) 72%);
  }
  .hero-logo { position: absolute; top: 18px; right: 18px; height: 26px; }
  .hero-text { position: absolute; left: 22px; right: 22px; bottom: 20px; color: #fff; }
  .hero-text h1 {
    font-family: 'Lora', Georgia, serif; font-weight: 600;
    font-size: clamp(24px, 5.4vw, 36px); line-height: 1.15; margin: 0 0 6px;
  }
  .hero-text p { margin: 0; font-size: 15px; opacity: 0.95; }
  .hero-text .when { color: var(--lime); font-weight: 700; font-size: 14px; margin-top: 8px; }

  .card {
    background: var(--card); border-radius: 16px; padding: 24px 22px; margin-top: 16px;
    box-shadow: 0 2px 12px rgba(25,40,50,0.07);
  }
  .card h2 {
    font-family: 'Lora', Georgia, serif; font-weight: 600; color: var(--teal);
    font-size: 22px; margin: 0 0 12px;
  }
  .card p { margin: 0 0 14px; color: var(--text-2); font-size: 15.5px; }
  .card p:last-child { margin-bottom: 0; }
  .rule { width: 46px; height: 3px; background: var(--lime); border-radius: 2px; margin-bottom: 16px; }

  .numbers { display: flex; flex-wrap: wrap; gap: 10px; margin-top: 18px; }
  .num { flex: 1 1 140px; background: #eef5f6; border-radius: 12px; padding: 14px 16px; }
  .num b {
    display: block; font-family: 'Lora', Georgia, serif; font-size: 26px;
    color: var(--teal); line-height: 1.1;
  }
  .num span { font-size: 13px; color: var(--text-2); }

  .next { border-left: 4px solid var(--lime); }
  .next h2 { color: var(--grape); }

  .note { font-size: 13.5px; color: var(--dim); }
  .note strong { color: var(--text-2); }

  a { color: var(--teal); text-underline-offset: 2px; }

  .foot { text-align: center; margin-top: 28px; color: var(--dim); font-size: 12.5px; }
  .foot img { height: 22px; opacity: 0.85; display: block; margin: 0 auto 10px; }

  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #0f1b1d; --card: #15262a; --text: #e8eeef;
      --text-2: #bcc9cc; --dim: #8fa0a4; --line: #24383d;
    }
    .num { background: #1b3034; }
    .card { box-shadow: none; border: 1px solid var(--line); }
    a { color: var(--lime); }
  }
`;

export default function App() {
  useEffect(() => {
    document.title = "Thank you - Integrating Scales in Planetary Biology";
  }, []);

  const asset = (name) => `${process.env.PUBLIC_URL}/${name}`;

  return (
    <>
      <style>{css}</style>
      <div className="wrap">
        <div className="hero">
          <img className="bg" src={asset("hero.jpg")} alt="" />
          <div className="hero-shade" />
          <img className="hero-logo" src={asset("sll-logo-neg.png")} alt="SciLifeLab" />
          <div className="hero-text">
            <h1>Integrating Scales in Planetary Biology</h1>
            <p>From Cells to Biodiversity &amp; Planetary Resilience</p>
            <div className="when">28-30 October 2026 · Uppsala, Sweden</div>
          </div>
        </div>

        <div className="card">
          <h2>Thank you</h2>
          <div className="rule" />
          <p>
            Around a hundred of you came to Uppsala for three days - cell biologists and
            ecologists, modellers and genomicists, funders and infrastructure people - to work
            out how biology connects across scales. Thank you for the talks, the posters, the
            arguments at the round tables, and the ideas that turned into teams.
          </p>
          <div className="numbers">
            <div className="num"><b>7</b><span>round table discussions</span></div>
            <div className="num"><b>10</b><span>Pitch Slam warm-up ideas</span></div>
            <div className="num"><b>5</b><span>teams pitched to the jury</span></div>
          </div>
        </div>

        <div className="card next">
          <h2>The next one is at EMBL</h2>
          <div className="rule" />
          <p>
            The next Planetary Biology conference will be organised by <strong>EMBL in
            Heidelberg</strong>. This meeting grew out of the 2025 EMBO workshop in Lisbon, and
            the thread continues there. We hope to see you.
          </p>
        </div>

        <div className="card">
          <h2>The app has been retired</h2>
          <div className="rule" />
          <p className="note">
            The conference app stopped working on 30 November 2026, when its database was
            deleted - 30 days after the conference, exactly as the privacy notice promised.
            Every profile, idea, team, chat message and table sign-up went with it. Nothing
            about any participant has been kept.
          </p>
          <p className="note">
            If you added the app to your home screen, that icon now opens this page. You can
            remove it like any other app.
          </p>
          <p className="note">
            The code lives on at{" "}
            <a href="https://github.com/OlgaVP-PB/pb2026-app" rel="noreferrer">
              github.com/OlgaVP-PB/pb2026-app
            </a>
            , should anyone care to build the next one.
          </p>
        </div>

        <div className="foot">
          <img src={asset("sll-logo-pos.png")} alt="SciLifeLab" />
          Organised by the SciLifeLab Planetary Biology strategic area.
          <br />
          <a href="https://www.scilifelab.se/strategic-areas/planetary-biology/" rel="noreferrer">
            scilifelab.se/strategic-areas/planetary-biology
          </a>
        </div>
      </div>
    </>
  );
}
