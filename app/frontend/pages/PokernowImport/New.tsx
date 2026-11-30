import { Head, router } from "@inertiajs/react";
import { FormEvent, useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table";

interface NewProps {
  club: { id: number; currency: string };
  game: { id: number; date: string };
  players: { id: number; name: string }[];
  errors?: { base?: string };
}

// A player found in the uploaded files, keyed by PokerNow's player id.
interface PokerNowPlayer {
  id: string;
  name: string;
  // Chips, from the ledger.
  buyIn?: number;
  net?: number;
}

// Reads CSV text into rows: quoted fields, doubled quotes, line breaks in quotes.
function parseCsv(text: string): string[][] {
  const rows: string[][] = [];
  let row: string[] = [];
  let field = "";
  let quoted = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) {
      if (c === '"' && text[i + 1] === '"') {
        field += '"';
        i++;
      } else if (c === '"') quoted = false;
      else field += c;
    } else if (c === '"') quoted = true;
    else if (c === ",") {
      row.push(field);
      field = "";
    } else if (c === "\n" || c === "\r") {
      if (c === "\r" && text[i + 1] === "\n") i++;
      row.push(field);
      rows.push(row);
      row = [];
      field = "";
    } else field += c;
  }
  if (field || row.length) rows.push([...row, field]);
  return rows;
}

function ledgerPlayers(text: string): PokerNowPlayer[] {
  const [header = [], ...rows] = parseCsv(text.replace(/^﻿/, ""));
  const col = (name: string) => header.indexOf(name);
  const [id, name, buyIn, net] = [
    col("player_id"),
    col("player_nickname"),
    col("buy_in"),
    col("net"),
  ];
  if (id < 0 || name < 0) throw new Error("That doesn't look like a PokerNow ledger.");

  const players = new Map<string, PokerNowPlayer>();
  for (const row of rows) {
    if (!row[id]) continue;
    const player = players.get(row[id]) ?? { id: row[id], name: "", buyIn: 0, net: 0 };
    player.name = row[name];
    player.buyIn! += parseFloat(row[buyIn]) || 0;
    player.net! += parseFloat(row[net]) || 0;
    players.set(row[id], player);
  }
  return [...players.values()];
}

function logPlayers(text: string): PokerNowPlayer[] {
  const [header = [], ...rows] = parseCsv(text.replace(/^﻿/, ""));
  const entry = header.indexOf("entry");
  if (entry < 0) throw new Error("That doesn't look like a PokerNow full log.");

  const players = new Map<string, PokerNowPlayer>();
  for (const row of rows) {
    for (const [, name, id] of (row[entry] ?? "").matchAll(/"([^"]+?) @ ([^"\s]+)"/g)) {
      players.set(id, { id, name });
    }
  }
  return [...players.values()];
}

const selectClass =
  "block shadow rounded-md border border-gray-400 outline-none px-2 py-1 w-full bg-white";

export default function New({ club, game, players, errors }: NewProps) {
  const [files, setFiles] = useState<{ ledger?: File; log?: File }>({});
  const [found, setFound] = useState<{
    ledger: PokerNowPlayer[];
    log: PokerNowPlayer[];
  }>({ ledger: [], log: [] });
  const [fileError, setFileError] = useState<string | null>(null);
  const [chipsPerUnit, setChipsPerUnit] = useState("1");
  const [mapping, setMapping] = useState<Record<string, string>>({});
  const [processing, setProcessing] = useState(false);

  // Ledger rows carry the money, so they win over the log for the same id.
  const pokerNowPlayers = useMemo(() => {
    const byId = new Map<string, PokerNowPlayer>();
    for (const p of [...found.log, ...found.ledger]) byId.set(p.id, p);
    return [...byId.values()].sort((a, b) => a.name.localeCompare(b.name));
  }, [found]);

  // A PokerNow nickname that matches a club player is that player, otherwise a new one.
  const defaultChoice = (name: string) =>
    String(
      players.find((p) => p.name.toLowerCase() === name.trim().toLowerCase())
        ?.id ?? "new",
    );

  const pickFile = async (kind: "ledger" | "log", file?: File) => {
    setFileError(null);
    setFiles((current) => ({ ...current, [kind]: file }));
    let detected: PokerNowPlayer[] = [];
    if (file) {
      try {
        const text = await file.text();
        detected = kind === "ledger" ? ledgerPlayers(text) : logPlayers(text);
      } catch (e) {
        setFileError(e instanceof Error ? e.message : String(e));
      }
    }
    setFound((current) => ({ ...current, [kind]: detected }));
    setMapping((current) => {
      const next = { ...current };
      for (const p of detected) next[p.id] ??= defaultChoice(p.name);
      return next;
    });
  };

  const chips = parseFloat(chipsPerUnit);
  const money = (amount?: number) =>
    amount === undefined || !(chips > 0)
      ? "–"
      : `${amount < 0 ? "-" : ""}${club.currency}${Math.abs(amount / chips).toFixed(2)}`;

  const submit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    router.post(
      `/clubs/${club.id}/games/${game.id}/pokernow_import`,
      {
        chips_per_unit: chipsPerUnit,
        mapping: Object.fromEntries(
          pokerNowPlayers.map((p) => [p.id, mapping[p.id] ?? "skip"]),
        ),
        ...(files.ledger && { ledger: files.ledger }),
        ...(files.log && { log: files.log }),
      },
      {
        forceFormData: true,
        onStart: () => setProcessing(true),
        onFinish: () => setProcessing(false),
      },
    );
  };

  return (
    <>
      <Head title="Import from PokerNow" />

      <div className="mx-auto md:w-2/3 w-full px-4 sm:px-8 pt-8 pb-12">
        <h1 className="font-bold text-4xl">Import from PokerNow</h1>
        <p className="text-xl mt-2">Game #{game.id} · {game.date}</p>

        <div className="mt-6 rounded-lg bg-gray-50 p-4 text-sm leading-6">
          <p className="font-semibold">In your PokerNow game, open Log / Ledger:</p>
          <ol className="list-decimal ml-5">
            <li>
              <span className="font-medium">Full log</span> → Download (it asks
              you to tick a captcha). Gives the playing stats.
            </li>
            <li>
              <span className="font-medium">Ledger</span> → Download. Fills in
              bought in and cashed out.
            </li>
          </ol>
          <p className="mt-2 text-gray-600">
            Upload either or both. Importing again replaces the amounts and stats
            of the players you import.
          </p>
        </div>

        {errors?.base && (
          <div className="mt-5 whitespace-pre-line rounded-lg bg-red-50 px-3 py-2 font-medium text-red-600">
            {errors.base}
          </div>
        )}

        <form onSubmit={submit} className="contents">
          <div className="grid sm:grid-cols-2 gap-4 my-5">
            <label className="block">
              <span>Ledger (ledger_….csv)</span>
              <input
                type="file"
                accept=".csv,text/csv"
                className="block mt-2 w-full text-sm"
                onChange={(e) => pickFile("ledger", e.target.files?.[0])}
              />
            </label>
            <label className="block">
              <span>Full log (poker_now_log_….csv)</span>
              <input
                type="file"
                accept=".csv,text/csv"
                className="block mt-2 w-full text-sm"
                onChange={(e) => pickFile("log", e.target.files?.[0])}
              />
            </label>
          </div>
          {fileError && (
            <div className="text-red-500 px-3 py-2 font-medium">{fileError}</div>
          )}

          <label className="block my-5">
            <span>PokerNow chips per {club.currency}1</span>
            <input
              type="number"
              min="0.01"
              step="any"
              value={chipsPerUnit}
              onChange={(e) => setChipsPerUnit(e.target.value)}
              className="block shadow rounded-md border border-gray-400 outline-none px-3 py-2 mt-2 w-full sm:w-48"
            />
            <span className="text-sm text-gray-500">
              E.g. 100 if a {club.currency}10 buy in was 1000 chips.
            </span>
          </label>

          {pokerNowPlayers.length > 0 && (
            <div className="my-6">
              <h2 className="font-bold text-2xl mb-3">Who is who</h2>
              <div className="overflow-x-auto rounded-md border">
                <Table>
                  <TableHeader>
                    <TableRow>
                      <TableHead>PokerNow name</TableHead>
                      <TableHead className="text-right">Bought in</TableHead>
                      <TableHead className="text-right">Net</TableHead>
                      <TableHead>Club player</TableHead>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {pokerNowPlayers.map((p) => (
                      <TableRow key={p.id}>
                        <TableCell>{p.name}</TableCell>
                        <TableCell className="text-right tabular-nums">
                          {money(p.buyIn)}
                        </TableCell>
                        <TableCell className="text-right tabular-nums">
                          {money(p.net)}
                        </TableCell>
                        <TableCell className="min-w-44">
                          <select
                            className={selectClass}
                            value={mapping[p.id] ?? "skip"}
                            onChange={(e) =>
                              setMapping((m) => ({ ...m, [p.id]: e.target.value }))
                            }
                          >
                            {players.map((player) => (
                              <option key={player.id} value={String(player.id)}>
                                {player.name}
                              </option>
                            ))}
                            <option value="new">New player “{p.name}”</option>
                            <option value="skip">Don't import</option>
                          </select>
                        </TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </div>
            </div>
          )}

          <button
            type="submit"
            disabled={processing || (!files.ledger && !files.log)}
            className="rounded-lg py-3 px-5 bg-blue-600 text-white inline-block text-sm sm:text-base cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {processing ? "Importing…" : "Import"}
          </button>
        </form>

        <Button
          variant={"secondary"}
          className="rounded-sm ml-3 py-6 px-5 text-sm sm:text-base cursor-pointer"
          onClick={() => router.visit(`/clubs/${club.id}/games/${game.id}`)}
        >
          Back to Game
        </Button>
      </div>
    </>
  );
}
