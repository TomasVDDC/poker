import { Head, Link, router } from "@inertiajs/react";
import { PlayerType } from "./types";
import { ClubType } from "../Club/types";
import { Button } from "@/components/ui/button";
import { Card, CardContent } from "@/components/ui/card";
import { Chart } from "@/pages/Player/components/chart";
import { HandStatsSummaryType } from "@/pages/Game/types";
import { HAND_STAT_COLUMNS } from "@/pages/Game/components/HandStatsTable";
import { StatHint } from "@/pages/Game/components/StatHint";
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from "@/components/ui/alert-dialog";

interface ShowProps {
  player: PlayerType;
  club: ClubType;
  flash: { notice?: string };
  read_only?: boolean;
  share_token?: string;
  // Lifetime stats over the games imported from PokerNow; null if none were.
  hand_stats: (HandStatsSummaryType & { games: number }) | null;
}

// const chart_data = [
//   { date: "January", Emilio: 186 },
//   { date: "February", Emilio: 305 },
//   { date: "March", Emilio: 237 },
//   { date: "April", Emilio: 73 },
//   { date: "May", Emilio: 209 },
//   { date: "June", Emilio: 214 },
// ];

export default function Show({
  player,
  club,
  chart_data,
  stats,
  hand_stats,
  flash,
  read_only,
  share_token,
}: ShowProps) {
  console.log("Show props:", {
    club,
    player,
    chart_data,
    stats,
    flash,
  });

  return (
    <>
      <Head title={`Player #${player.id}`} />

      <div className="mx-auto md:w-2/3 w-full px-8 pt-8">
        <div className="mx-auto">
          {flash.notice && (
            <p className="py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-lg inline-block">
              {flash.notice}
            </p>
          )}

          <h1 className="font-bold text-4xl">{player.name}</h1>

          <h2 className="mt-8 mb-3 font-semibold text-lg text-muted-foreground">
            Statistics
          </h2>
          <Card className="shadow-sm rounded-xl">
            <CardContent className="flex flex-wrap justify-between gap-4">
              <div className="flex items-center gap-2">
                <p className="text-muted-foreground text-sm">Games Played</p>
                <p className="text-xl font-bold">{stats.number_of_games}</p>
              </div>
              <div className="flex items-center gap-2">
                <p className="text-muted-foreground text-sm">Biggest Win</p>
                <p className="text-xl font-bold text-green-600">
                  {stats.biggest_win}
                </p>
              </div>
              <div className="flex items-center gap-2">
                <p className="text-muted-foreground text-sm">Biggest Loss</p>
                <p className="text-xl font-bold text-red-600">
                  {stats.biggest_loss}
                </p>
              </div>
            </CardContent>
          </Card>

          {hand_stats && (
            <>
              <h2 className="mt-8 mb-1 font-semibold text-lg text-muted-foreground">
                Playing Style
              </h2>
              <p className="mb-3 text-sm text-muted-foreground">
                {`Over ${hand_stats.hands} hands in ${hand_stats.games} game${hand_stats.games === 1 ? "" : "s"} imported from PokerNow. Hover or tap a stat for what it means.`}
              </p>
              <Card className="shadow-sm rounded-xl">
                <CardContent className="grid grid-cols-2 sm:grid-cols-4 gap-4">
                  {HAND_STAT_COLUMNS.filter((c) => c.key !== "hands").map(
                    (column) => (
                      <div key={column.key}>
                        <StatHint
                          column={column}
                          className="text-muted-foreground text-sm"
                        />
                        <p className="text-xl font-bold tabular-nums">
                          {hand_stats[column.key]}
                        </p>
                      </div>
                    ),
                  )}
                </CardContent>
              </Card>
            </>
          )}

          <h2 className="mt-8 mb-3 font-semibold text-lg text-muted-foreground">
            Win/Loss History
          </h2>
          <Chart data={chart_data} players={[player]} currency={club.currency} />

          <Button
            onClick={() =>
              read_only
                ? router.get(`/clubs/shared/${share_token}`)
                : router.get(`/clubs/${club.id}`)
            }
            className="mt-2 text-gray-700 hover:bg-gray-100 rounded-lg py-3 px-5 bg-gray-100 sm:text-base text-sm cursor-pointer"
          >
            Back to club
          </Button>
          {/*<Button
            onClick={() =>
              router.get(`/clubs/${club.id}/players/${player.id}/edit`)
            }
            className="ml-2 mt-2 text-gray-700 hover:bg-gray-100 rounded-lg py-3 px-5 bg-gray-100 sm:text-base text-sm cursor-pointer"
          >
            Edit this player
          </Button>
          <div className="inline-block ml-2">
            <AlertDialog>
              <AlertDialogTrigger asChild>
                <Button className="mt-2 text-gray-700 hover:bg-gray-100 rounded-lg py-3 px-5 bg-gray-100 sm:text-base text-sm cursor-pointer">
                  Destroy this player
                </Button>
              </AlertDialogTrigger>
              <AlertDialogContent>
                <AlertDialogHeader>
                  <AlertDialogTitle>Are you absolutely sure?</AlertDialogTitle>
                  <AlertDialogDescription>
                    This action cannot be undone. This will permanently delete
                    the player and remove your data from our servers.
                  </AlertDialogDescription>
                </AlertDialogHeader>
                <AlertDialogFooter>
                  <AlertDialogCancel>Cancel</AlertDialogCancel>
                  <AlertDialogAction
                    onClick={() =>
                      router.delete(`/clubs/${club.id}/players/${player.id}`)
                    }
                  >
                    Continue
                  </AlertDialogAction>
                </AlertDialogFooter>
              </AlertDialogContent>
            </AlertDialog>{" "}
          </div>*/}
        </div>
      </div>
    </>
  );
}
