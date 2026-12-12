require_relative "test_helper"

# BAA seminar program 2027 — the same contract as events 2026: explicit
# static data (EVENTS_2027 in context.rb) with hand-maintained past/nearest
# flags, no clock in the build path, upcoming section before the archive,
# four labeled columns and mobile cards driven by td data-labels.
class Events2027Test < Minitest::Test
  PAGES = {
    ["views.event2027", "wydarzenia/2027.html", "pl"] => {
      upcoming_id: "nadchodzace",
      archive_id: "archiwum",
      headers: %w[Data Wydarzenie Lokalizacja Instruktor],
      labels: %w[Data Wydarzenie Lokalizacja Instruktor],
      empty_probe: "Aktualnie nie ma ogłoszonych nadchodzących wydarzeń."
    },
    ["views.en.event2027", "en/events/2027.html", "en"] => {
      upcoming_id: "upcoming",
      archive_id: "archive",
      headers: %w[Date Event Location Instructor],
      labels: %w[Date Event Location Instructor],
      empty_probe: "There are currently no announced upcoming events."
    }
  }.freeze

  def render_view(key, path)
    Site::Container[key].(context: make_context(current_path: path, root: site_root)).to_s
  end

  def test_program_keeps_all_ten_events_in_chronological_order
    data = Site::View::Context::EVENTS_2027
    assert_equal 10, data.size, "the 2027 program must keep all ten dates"

    expected_order = [
      "BAA Kangeiko",
      "BAA Seminar in Pleven",
      "BAA Seminar in Pazardzhik",
      "BAA Seminar in Kostinbrod",
      "BAA Summer Camp",
      "BAA Kenshusey / Sesshin Program",
      "BAA International Seminar",
      "BAA Seminar in Varna",
      "BAA Seminar",
      "BAA Seminar in Elin Pelin"
    ]
    assert_equal expected_order, data.map { |e| e[:event] }

    assert_equal 1, data.count { |e| e[:nearest] }, "exactly one nearest event"
    assert data.first[:nearest], "the season opener is the nearest event"
    assert_equal 0, data.count { |e| e[:past] }, "no 2027 event is past yet"
  end

  def test_all_dates_locations_and_instructors_rendered_in_both_languages
    data = Site::View::Context::EVENTS_2027

    PAGES.each do |(key, path, _lang), _exp|
      html = render_view(key, path)

      data.each do |entry|
        %i[date event location instructor].each do |field|
          assert_includes html, entry[field].to_s,
            "#{path}: #{field} #{entry[field].inspect} must be preserved"
        end
      end

      positions = data.map { |e| html.index(%(data-label="Date">#{e[:date]})) || html.index(%(data-label="Data">#{e[:date]})) }
      assert positions.all?, "#{path}: every event row must render"
      assert_equal positions.sort, positions,
        "#{path}: upcoming section keeps chronological data order"
    end
  end

  def test_upcoming_section_renders_before_archive_with_resolving_index
    PAGES.each do |(key, path, _lang), exp|
      html = render_view(key, path)

      upcoming_at = html.index(%(id="#{exp[:upcoming_id]}"))
      archive_at = html.index(%(id="#{exp[:archive_id]}"))
      refute_nil upcoming_at, "#{path}: upcoming section must render"
      refute_nil archive_at, "#{path}: archive section must render"
      assert_operator upcoming_at, :<, archive_at,
        "#{path}: upcoming must come before the archive"

      nav = html[%r{<nav class="events-index".*?</nav>}m]
      refute_nil nav, "#{path}: section index nav must render"
      ["##{exp[:upcoming_id]}", "##{exp[:archive_id]}"].each do |href|
        assert_includes nav, %(href="#{href}"), "#{path}: index must link #{href}"
        assert_includes html, %(id="#{href[1..]}"),
          "#{path}: index link #{href} must resolve to an id"
      end
    end
  end

  def test_tables_keep_labeled_columns_and_data_labels_for_cards
    PAGES.each do |(key, path, _lang), exp|
      html = render_view(key, path)

      assert_equal 1, html.scan(/<table class="events-table">/).size,
        "#{path}: an empty archive renders a message, not a bare table"
      exp[:headers].each do |header|
        assert_equal 1, html.scan(%(<th scope="col">#{header}</th>)).size,
          "#{path}: upcoming table keeps the labeled #{header} column"
      end

      cells = html.scan(%r{<td data-label="([^"]+)">}).flatten
      assert_equal 10 * 4, cells.size,
        "#{path}: all 40 cells carry a data-label for card mode"
      assert_equal exp[:labels].sort, cells.uniq.sort,
        "#{path}: data-labels must match the visible column headers"

      refute_includes html, "table-scroll"
      refute_includes html, '<th scope="col">Status</th>'
      refute_includes html, "status-badge"
    end
  end

  def test_pl_en_parity_same_program_both_languages
    pl = render_view("views.event2027", "wydarzenia/2027.html")
    en = render_view("views.en.event2027", "en/events/2027.html")

    Site::View::Context::EVENTS_2027.each do |entry|
      %i[date event location instructor].each do |field|
        assert_includes pl, entry[field].to_s, "PL must carry #{entry[field].inspect}"
        assert_includes en, entry[field].to_s, "EN must carry the same #{entry[field].inspect}"
      end
    end

    assert_equal pl.scan(/<tr/).size, en.scan(/<tr/).size,
      "both languages render the same row count"
  end

  def test_partition_helpers_boundary_shapes_without_a_clock
    ctx = make_context(current_path: "wydarzenia/2027.html", root: site_root)
    data = Site::View::Context::EVENTS_2027

    assert_equal 10, ctx.events_2027_upcoming(data).size
    assert_empty ctx.events_2027_archive(data)

    all_past = data.map { |e| e.merge(past: true, nearest: false) }
    assert_empty ctx.events_2027_upcoming(all_past)
    assert_equal 10, ctx.events_2027_archive(all_past).size

    assert_empty ctx.events_2027_upcoming([])
    assert_empty ctx.events_2027_archive([])
  end

  def test_no_clock_in_2027_events_build_path
    [
      File.read(site_root.join("templates/wydarzenia/2027.html.erb")),
      File.read(site_root.join("templates/wydarzenia/2027_en.html.erb"))
    ].each do |src|
      refute_match(/Time\.|Date\.|DateTime/, src,
        "events templates must not consult a clock")
    end

    context_src = File.read(site_root.join("lib/site/view/context.rb"))
    events_src = context_src[context_src.index("EVENTS_2027")...context_src.index("def canonical_url")]
    refute_nil events_src, "EVENTS_2027 block must exist before canonical_url"
    refute_match(/Time\.now|Date\.today|Time\.new|Date\.new/, events_src,
      "events data and helpers must be static for a deterministic build")
  end

  def test_empty_states_and_cross_link_are_server_rendered
    {
      "templates/wydarzenia/2027.html.erb" => {
        empty: "Aktualnie nie ma ogłoszonych nadchodzących wydarzeń.",
        archive: "Archiwum 2027 pojawi się po zakończeniu sezonu.",
        cross: "/wydarzenia/2026.html"
      },
      "templates/wydarzenia/2027_en.html.erb" => {
        empty: "There are currently no announced upcoming events.",
        archive: "The 2027 archive opens once the season is over.",
        cross: "/en/events/2026.html"
      }
    }.each do |template, exp|
      raw = File.read(site_root.join(template))
      assert_includes raw, "if upcoming.empty?", "#{template}: server-rendered empty branch"
      assert_includes raw, exp[:empty], "#{template}: honest no-dates message"
      assert_includes raw, exp[:archive], "#{template}: archive placeholder for the open season"
      assert_includes raw, %(href="#{exp[:cross]}"), "#{template}: link to the previous season"
    end
  end

  def test_2026_page_links_forward_to_2027
    {
      "templates/wydarzenia/2026.html.erb" => "/wydarzenia/2027.html",
      "templates/wydarzenia_en.html.erb" => "/en/events/2027.html"
    }.each do |template, href|
      raw = File.read(site_root.join(template))
      assert_includes raw, %(href="#{href}"),
        "#{template}: the closing season must point to the new program"
    end
  end

  def test_navigation_links_the_2027_page_in_both_languages
    {
      "templates/layouts/_nav.html.erb" => "/wydarzenia/2027.html",
      "templates/layouts/_nav_en.html.erb" => "/en/events/2027.html"
    }.each do |template, href|
      raw = File.read(site_root.join(template))
      assert_includes raw, %(href="#{href}"),
        "#{template}: the program must be reachable from the main navigation"
      assert_operator raw.index(%(href="#{href}")), :<,
        raw.index(href.sub("2027", "2026")),
        "#{template}: the current season leads the previous one"
    end
  end
end
