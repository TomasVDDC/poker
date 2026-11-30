require "test_helper"

class PokerNow::ImportTest < ActiveSupport::TestCase
  HUD = "tsIuLJib3K"
  VILLAIN = "j-teXfU_4P"
  CY = "c3Xy-1"

  setup do
    @game = games(:one)
    @club = @game.club
    @game.player_sessions.destroy_all
    @hud = Player.create!(club: @club, name: "Hud-Test")
    @villain = Player.create!(club: @club, name: "Victor")
    @ledger = file_fixture("pokernow_ledger.csv").read
    @log = file_fixture("pokernow_log.csv").read
  end

  def import(**options)
    PokerNow::Import.new(game: @game, ledger: @ledger, log: @log, chips_per_unit: 100,
      mapping: { HUD => @hud.id, VILLAIN => @villain.id, CY => "new" }, **options)
  end

  test "fills money from the ledger in the club's currency" do
    assert import.save

    hud = @game.player_sessions.find_by!(player: @hud)
    assert_equal [ BigDecimal("10"), BigDecimal("8.8") ], [ hud.amount_in, hud.amount_out ]

    # Two stints at the table add up.
    villain = @game.player_sessions.find_by!(player: @villain)
    assert_equal [ BigDecimal("15"), BigDecimal("16.5") ], [ villain.amount_in, villain.amount_out ]
  end

  test "stores hand stats with the biggest pot converted to money" do
    assert import.save

    stats = @game.player_sessions.find_by!(player: @villain).hand_stats
    assert_equal 2, stats["hands"]
    assert_equal 7.8, stats["biggest_pot"]
  end

  test "creates a player for a new nickname and keeps the log" do
    assert_difference -> { @club.players.count }, 1 do
      assert import.save
    end

    cy = @club.players.find_by!(name: "Cy")
    assert_equal BigDecimal("-0.3"), @game.player_sessions.find_by!(player: cy).net_profit
    assert_equal @log, @game.reload.game_log.content
  end

  test "new reuses an existing player with the same name in another case" do
    Player.create!(club: @club, name: "cy")
    assert_no_difference -> { @club.players.count } do
      assert import.save
    end
  end

  test "two PokerNow ids for one player are added together" do
    assert import(mapping: { HUD => @hud.id, VILLAIN => @hud.id }).save

    session = @game.player_sessions.find_by!(player: @hud)
    assert_equal BigDecimal("25"), session.amount_in
    assert_equal 4, session.hand_stats["hands"]
  end

  test "skipped players get no session" do
    assert import(mapping: { HUD => @hud.id, VILLAIN => "skip" }).save
    assert_equal [ @hud ], @game.player_sessions.map(&:player)
  end

  test "a log on its own updates stats of sessions already entered" do
    PlayerSession.create!(game: @game, player: @hud, amount_in: 10, amount_out: 20)

    assert import(ledger: nil, mapping: { HUD => @hud.id }).save
    session = @game.player_sessions.find_by!(player: @hud)
    assert_equal BigDecimal("20"), session.amount_out
    assert_equal 2, session.hand_stats["hands"]
  end

  test "a log on its own cannot invent a session, and nothing is saved" do
    result = nil
    assert_no_difference [ -> { Player.count }, -> { PlayerSession.count }, -> { GameLog.count } ] do
      result = import(ledger: nil)
      assert_not result.save
    end
    assert_match "has no session in this game yet", result.errors.join
  end

  test "rejects a player from another club" do
    outsider = Player.create!(club: clubs(:two), name: "Outsider")
    result = import(mapping: { HUD => outsider.id })
    assert_not result.save
    assert_match "isn't in this club", result.errors.join
  end

  test "reports an unreadable file instead of raising" do
    result = import(ledger: "not,a,ledger\n1,2,3\n")
    assert_not result.save
    assert_match "missing", result.errors.join
  end

  test "requires a file and a positive chip value" do
    assert_not import(ledger: nil, log: nil).save
    assert_not import(chips_per_unit: 0).save
    assert_not import(chips_per_unit: "abc").save
  end
end
