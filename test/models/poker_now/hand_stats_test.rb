require "test_helper"

class PokerNow::HandStatsTest < ActiveSupport::TestCase
  HUD = "tsIuLJib3K"
  VILLAIN = "j-teXfU_4P"
  CY = "c3Xy-1"

  setup do
    @messages = PokerNow::HandStats.messages(file_fixture("pokernow_log.csv").read)
    @stats = PokerNow::HandStats.compute(@messages)
  end

  test "reads the log oldest entry first" do
    assert_equal 'The player "hud-test @ tsIuLJib3K" requested a seat.', @messages.first
    assert_equal "-- ending hand #2 --", @messages.last
  end

  test "falls back to file order reversed when there is no order column" do
    csv = "entry,at\n-- ending hand #1 --,b\n-- starting hand #1 --,a\n"
    assert_equal [ "-- starting hand #1 --", "-- ending hand #1 --" ], PokerNow::HandStats.messages(csv)
  end

  test "rejects a file that is not a PokerNow log" do
    assert_raises(PokerNow::InvalidFile) { PokerNow::HandStats.messages("name,amount\nbob,3\n") }
  end

  test "counts the raiser who 3-bets and folds the turn" do
    assert_equal({
      "name" => "hud-test", "hands" => 2, "vpip" => 2, "pfr" => 2,
      "three_bet_chances" => 1, "three_bets" => 1, "preflop_folds" => 0,
      "faced_bets" => 1, "folds_to_bet" => 1,
      "aggressive_actions" => 2, "passive_actions" => 0,
      "hands_won" => 1, "biggest_pot" => 80.0
    }, @stats[HUD])
  end

  test "counts the caller who folds a flop and wins a pot" do
    assert_equal({
      "name" => "villain", "hands" => 2, "vpip" => 2, "pfr" => 1,
      "three_bet_chances" => 1, "three_bets" => 0, "preflop_folds" => 0,
      "faced_bets" => 2, "folds_to_bet" => 1,
      "aggressive_actions" => 1, "passive_actions" => 1,
      "hands_won" => 1, "biggest_pot" => 780.0
    }, @stats[VILLAIN])
  end

  test "a blind who folds is dealt in without putting money in voluntarily" do
    cy = @stats[CY]
    assert_equal [ 1, 0, 0, 1, 0 ], cy.values_at("hands", "vpip", "pfr", "preflop_folds", "three_bet_chances")
  end

  test "summary turns counts into percentages" do
    assert_equal({
      hands: 2, vpip: "100%", pfr: "50%", three_bet: "0%", fold_preflop: "0%",
      fold_to_bet: "50%", aggression: "1.0", hands_won: "50%"
    }, PokerNow::HandStats.summary(@stats[VILLAIN]))
  end

  test "summary shows aggression without calls as infinite and missing samples as a dash" do
    summary = PokerNow::HandStats.summary(@stats[HUD])
    assert_equal "∞", summary[:aggression]
    assert_equal "–", PokerNow::HandStats.summary(@stats[CY])[:fold_to_bet]
  end

  test "combine adds counts and keeps the biggest pot" do
    combined = PokerNow::HandStats.combine([ @stats[HUD], @stats[VILLAIN], nil ])
    assert_equal 4, combined["hands"]
    assert_equal 2, combined["hands_won"]
    assert_equal 780.0, combined["biggest_pot"]
    assert_nil PokerNow::HandStats.combine([])
  end
end
