// Mathes the game model
export interface GameType {
  id: number;
  club_id: number;
  buy_in: number;
  formatted_buy_in: string;
  date: string;
}

// For displaying in the a table
export type GameListItemType = {
  id: number;
  club_id: number;
  pot: number;
  formatted_buy_in: string;
  date: string;
  player_count: number;
};

// Playing stats from an imported PokerNow log (PokerNow::HandStats.summary),
// already formatted: percentages like "23%", "–" when there is no sample.
export interface HandStatsSummaryType {
  hands: number;
  vpip: string;
  pfr: string;
  three_bet: string;
  fold_preflop: string;
  fold_to_bet: string;
  aggression: string;
  hands_won: string;
  biggest_pot: string;
}

export type GameHandStatsType = HandStatsSummaryType & { player_name: string };

export type GameFormType = Omit<
  GameType,
  "id" | "club_id" | "formatted_buy_in"
>;
