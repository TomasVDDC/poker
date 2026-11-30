import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table";
import { GameHandStatsType, HandStatsSummaryType } from "../types";
import { StatHint } from "./StatHint";

export interface HandStatColumn {
  key: keyof HandStatsSummaryType;
  // Short header label.
  label: string;
  // What the stat is, in words.
  name: string;
  meaning: string;
  // How to read a value, where that helps.
  reading?: string;
}

export const HAND_STAT_COLUMNS: HandStatColumn[] = [
  {
    key: "hands",
    label: "Hands",
    name: "Hands played",
    meaning: "Hands they were dealt into.",
    reading: "The more hands, the more the other stats can be trusted.",
  },
  {
    key: "vpip",
    label: "VPIP",
    name: "Voluntarily put money in pot",
    meaning:
      "How often they chose to play a hand before the flop, by calling or raising. Posting a blind doesn't count.",
    reading: "Around 20–30% is tight; 40% and up plays lots of hands.",
  },
  {
    key: "pfr",
    label: "PFR",
    name: "Pre-flop raise",
    meaning: "How often they raised before the flop.",
    reading:
      "Close to their VPIP: they raise the hands they play. Far below it: they mostly call.",
  },
  {
    key: "three_bet",
    label: "3-bet",
    name: "Re-raise before the flop",
    meaning:
      "When someone else raised before the flop, how often they raised again instead of calling or folding.",
    reading: "Above 10% is aggressive; near 0% they only re-raise big hands.",
  },
  {
    key: "fold_preflop",
    label: "Fold pre",
    name: "Fold before the flop",
    meaning: "How often they threw their hand away before the flop.",
  },
  {
    key: "fold_to_bet",
    label: "Fold to bet",
    name: "Fold when bet into",
    meaning:
      "After the flop, how often they folded when someone bet or raised into them.",
    reading: "High: easy to push off a hand. Low: hard to bluff.",
  },
  {
    key: "aggression",
    label: "Aggression",
    name: "Aggression factor",
    meaning: "After the flop, how many bets and raises they make for every call.",
    reading:
      "Above 2 is aggressive, below 1 is passive. ∞ means they bet or raised but never called.",
  },
  {
    key: "hands_won",
    label: "Won",
    name: "Hands won",
    meaning: "Share of their hands where they took the pot (or part of it).",
  },
  {
    key: "biggest_pot",
    label: "Biggest pot",
    name: "Biggest pot won",
    meaning: "The largest pot they won in a single hand.",
  },
];

export function HandStatsTable({ stats }: { stats: GameHandStatsType[] }) {
  return (
    <div className="overflow-x-auto rounded-md border">
      <Table>
        <TableHeader>
          <TableRow>
            <TableHead className="sm:text-base">Name</TableHead>
            {HAND_STAT_COLUMNS.map((column) => (
              <TableHead key={column.key} className="text-right sm:text-base">
                <StatHint column={column} />
              </TableHead>
            ))}
          </TableRow>
        </TableHeader>
        <TableBody>
          {stats.map((row) => (
            <TableRow key={row.player_name}>
              <TableCell>{row.player_name}</TableCell>
              {HAND_STAT_COLUMNS.map((column) => (
                <TableCell key={column.key} className="text-right tabular-nums">
                  {row[column.key]}
                </TableCell>
              ))}
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </div>
  );
}
