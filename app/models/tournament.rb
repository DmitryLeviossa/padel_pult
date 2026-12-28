# == Schema Information
#
# Table name: tournaments
#
#  id                             :bigint           not null, primary key
#  description                    :text
#  end_date                       :datetime         not null
#  groups_count                   :integer
#  loser_bracket                  :boolean          default(FALSE), not null
#  max_participants               :integer          default(16), not null
#  name                           :string           not null
#  online_slide_interval          :integer          default(10), not null
#  online_slides                  :jsonb            not null
#  pairs_to_bracket               :integer
#  placement_points               :jsonb            not null
#  ranking_method                 :string           default("score_delta"), not null
#  rounds_count                   :integer
#  send_match_results_to_telegram :boolean          default(TRUE), not null
#  start_date                     :datetime         not null
#  status                         :string           default("draft"), not null
#  type                           :string           default("olympic"), not null
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  club_id                        :bigint
#  league_id                      :bigint           not null
#
# Indexes
#
#  index_tournaments_on_club_id    (club_id)
#  index_tournaments_on_league_id  (league_id)
#
# Foreign Keys
#
#  fk_rails_...  (club_id => clubs.id)
#  fk_rails_...  (league_id => leagues.id)
#
class Tournament < ApplicationRecord
  self.inheritance_column = nil
  GROUP_LABELS = %w[А Б В Г Д Е Ж З И К Л М Н О П Р С Т У Ф Х Ц Ч Ш Щ Э Ю Я].freeze
  TYPE_LABELS = {
    "olympic" => "Олимпийский",
    "round_robin" => "Круговой",
    "mixed" => "Смешанный",
    "americano" => "Американо",
    "mexicano" => "Мексикано"
  }.freeze

  ONLINE_SLIDES = {
    "standings" => { label: "Таблица результатов", types: %w[round_robin] },
    "rounds" => { label: "Раунды", types: %w[round_robin] },
    "groups" => { label: "Группы", types: %w[round_robin olympic mixed americano mexicano] },
    "main_bracket" => { label: "Основной турнир", types: %w[olympic mixed] },
    "extra_bracket" => { label: "Доп. турнир", types: %w[olympic mixed] },
    "custom_brackets" => { label: "Дополнительные сетки", types: %w[round_robin olympic mixed americano mexicano] },
    "match_results" => { label: "Результаты матчей", types: %w[round_robin olympic mixed americano mexicano] }
  }.freeze

  belongs_to :league
  belongs_to :club
  has_many :brackets, dependent: :destroy
  has_many :matches, dependent: :destroy
  has_many :pairs, dependent: :destroy
  has_many :tournament_participants, dependent: :destroy

  enum :status, { draft: "draft", registration: "registration", active: "active", completed: "completed", cancelled: "cancelled" }
  enum :type, { olympic: "olympic", round_robin: "round_robin", mixed: "mixed", americano: "americano", mexicano: "mexicano" }
  enum :ranking_method, { score_delta: "score_delta", by_wins: "by_wins" }

  validates :start_date, presence: true
  validates :end_date, presence: true
  validates :groups_count, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :pairs_to_bracket, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :rounds_count, numericality: { only_integer: true, greater_than: 0 }, if: :individual_rotation?
  validates :online_slide_interval,
            numericality: { only_integer: true, greater_than_or_equal_to: 5, less_than_or_equal_to: 120, message: "должно быть целым числом от 5 до 120" }
  validate :end_date_not_before_start_date
  validate :placement_points_valid
  validate :mixed_config_present, if: :mixed?
  validate :pairs_to_bracket_valid_for_groups, if: :mixed?
  validate :league_quota_available, on: :create
  validate :type_unchanged_when_active, on: :update

  after_create :decrement_league_quota
  after_create :generate_match_structure
  after_update :regenerate_match_structure, if: :structure_params_changed?

  def all_matches_completed?
    real = matches.where.not(pair1_id: nil, pair2_id: nil)
    real.any? && !real.pending.exists?
  end

  def editable?
    !completed?
  end

  def individual_rotation?
    americano? || mexicano?
  end

  def type_locked?
    active?
  end

  def max_pairs
    max_participants / 2
  end

  def points_for_place(position)
    Array(placement_points).each do |rule|
      from = rule["from"].to_i
      to   = rule["to"].to_i
      return rule["points"].to_i if position >= from && position <= to
    end
    0
  end

  def bracket_slot_labels
    return {} unless pairs_to_bracket && groups_count

    labels_by_group = Array.new(groups_count) do |g_idx|
      Array.new(pairs_to_bracket) { |rank_idx| "#{group_label(g_idx)}#{rank_idx + 1}" }
    end

    build_stage_slot_labels(labels_by_group, min_total_pairs: 4)
  end

  def loser_bracket_slot_labels
    return {} unless pairs_to_bracket && groups_count

    labels_by_group = inferred_group_sizes.each_with_index.map do |group_size, g_idx|
      next [] if group_size <= pairs_to_bracket

      ((pairs_to_bracket + 1)..group_size).map { |rank| "#{group_label(g_idx)}#{rank}" }
    end

    build_stage_slot_labels(labels_by_group, min_total_pairs: 2)
  end

  def online_slides=(value)
    hash = value.respond_to?(:to_unsafe_h) ? value.to_unsafe_h : value
    return super(hash) unless hash.is_a?(Hash)

    caster = ActiveModel::Type::Boolean.new
    normalized = hash.stringify_keys.slice(*ONLINE_SLIDES.keys).transform_values { |v| caster.cast(v) }
    super(normalized)
  end

  def online_slide_enabled?(key)
    slides = online_slides || {}
    return true unless slides.key?(key.to_s)

    ActiveModel::Type::Boolean.new.cast(slides[key.to_s])
  end

  def online_slide_option?(key)
    ONLINE_SLIDES.dig(key.to_s, :types)&.include?(type) || false
  end

  def any_online_slide_enabled?
    ONLINE_SLIDES.any? { |key, meta| meta[:types].include?(type) && online_slide_enabled?(key) }
  end

  def online_slide_interval_ms
    online_slide_interval.to_i * 1000
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[name status type start_date end_date club_id]
  end

  def self.ransackable_associations(_auth_object = nil)
    %w[club]
  end

  private

  def build_stage_slot_labels(labels_by_group, min_total_pairs:)
    total = labels_by_group.sum(&:length)
    return {} if total < min_total_pairs

    n = [ 2, 2**Math.log2(total).ceil ].max
    slots = build_stage_slots(labels_by_group, n)

    (n / 2).times.each_with_object({}) do |i, map|
      map[i + 1] = { pair1: slots[i], pair2: slots[n - 1 - i] }
    end
  end

  def build_stage_slots(labels_by_group, n)
    slots = Array.new(n, nil)
    sf1 = []
    sf2 = []

    labels_by_group.each_with_index do |group_labels, g_idx|
      group_labels.each_with_index do |label, rank_idx|
        ((g_idx + rank_idx).even? ? sf1 : sf2) << label
      end
    end

    fill_stage_half(sf1, slots, (0...n / 4).to_a + (3 * n / 4...n).to_a.reverse)
    fill_stage_half(sf2, slots, (n / 4...n / 2).to_a + (n / 2...3 * n / 4).to_a.reverse)
    slots
  end

  def fill_stage_half(labels, slots, slot_indices)
    half = slot_indices.length / 2
    labels.each_with_index do |label, i|
      idx =
        if i < half
          slot_indices[i]
        else
          slot_indices[slot_indices.length - 1 - (i - half)]
        end
      slots[idx] = label if idx
    end
  end

  def group_label(group_index)
    GROUP_LABELS[group_index] || (group_index + 1).to_s
  end

  def inferred_group_sizes
    assigned_sizes = assigned_group_sizes
    return assigned_sizes if assigned_sizes.sum.positive?

    total_pairs = pairs.count
    base = total_pairs / groups_count
    remainder = total_pairs % groups_count
    Array.new(groups_count) { |idx| base + (idx < remainder ? 1 : 0) }
  end

  def assigned_group_sizes
    sizes = Array.new(groups_count, 0)
    assigned = Hash.new { |h, k| h[k] = [] }

    matches.group_stage
           .joins(:bracket)
           .where(brackets: { group_number: 1..groups_count })
           .pluck("brackets.group_number", :pair1_id, :pair2_id)
           .each do |group_number, pair1_id, pair2_id|
      assigned[group_number].concat([ pair1_id, pair2_id ].compact)
    end

    (1..groups_count).each do |group_number|
      sizes[group_number - 1] = assigned[group_number].uniq.count
    end

    sizes
  end

  def league_quota_available
    return unless league&.tournaments_quota
    errors.add(:base, "квота на создание турниров в этой лиге исчерпана") if league.tournaments_quota <= 0
  end

  def decrement_league_quota
    league.decrement!(:tournaments_quota) if league.tournaments_quota&.positive?
  end

  def generate_match_structure
    Tournaments::Matches::StructureGenerator.new(self).call
  end

  def regenerate_match_structure
    Tournaments::Matches::StructureGenerator.new(self).call
  end

  def structure_params_changed?
    return false if active? || completed?

    saved_changes.keys.any? { |k| %w[max_participants type groups_count pairs_to_bracket loser_bracket].include?(k) }
  end

  def type_unchanged_when_active
    return unless active? && type_changed?

    errors.add(:type, "нельзя изменить у активного турнира")
  end

  def mixed_config_present
    errors.add(:groups_count, :blank) if groups_count.blank?
    errors.add(:pairs_to_bracket, :blank) if pairs_to_bracket.blank?
  end

  def pairs_to_bracket_valid_for_groups
    return unless pairs_to_bracket && groups_count&.positive?
    total = pairs_to_bracket * groups_count
    if total > max_pairs
      errors.add(:pairs_to_bracket, "слишком много: #{total} пар не помещается в #{max_pairs} (#{pairs_to_bracket} × #{groups_count} групп)")
    end
  end

  def end_date_not_before_start_date
    return unless start_date && end_date
    errors.add(:end_date, "не может быть раньше даты начала") if end_date < start_date
  end

  def placement_points_valid
    rules = Array(placement_points)
    rules.each_with_index do |rule, i|
      from   = rule["from"].to_i
      to     = rule["to"].to_i
      points = rule["points"].to_i

      if from < 1 || to < 1
        errors.add(:placement_points, "rule #{i + 1}: place must be >= 1")
        next
      end

      if from > to
        errors.add(:placement_points, "rule #{i + 1}: 'from' must be <= 'to'")
        next
      end

      errors.add(:placement_points, "rule #{i + 1}: points must be > 0") if points < 1
    end

    # Check for overlapping ranges
    sorted = rules.map { |r| [ r["from"].to_i, r["to"].to_i ] }.sort_by(&:first)
    sorted.each_cons(2) do |(_, prev_to), (next_from, _)|
      errors.add(:placement_points, "ranges must not overlap") if next_from <= prev_to
    end
  end
end
