require 'json'

module Jekyll
  module MbtiUtil
    def self.load_json(site, path)
      file = File.join(site.source, path)
      return [] unless File.exist?(file)
      JSON.parse(File.read(file, encoding: 'utf-8'))
    rescue => e
      Jekyll.logger.warn "MbtiGenerator:", "#{path} 로드 실패: #{e.message}"
      []
    end

    AXIS_INFO = {
      'E' => '사람들과 어울리며 에너지를 얻는', 'I' => '혼자만의 시간에서 에너지를 얻는',
      'S' => '현실적이고 구체적인 정보를 중시하는', 'N' => '가능성과 큰 그림을 중시하는',
      'T' => '논리와 원칙을 기준으로 판단하는', 'F' => '사람과 관계를 기준으로 판단하는',
      'J' => '계획적이고 체계적으로 움직이는', 'P' => '유연하고 즉흥적으로 움직이는'
    }.freeze

    SCORE_LABEL = {
      100 => ['천생연분', '서로가 서로를 가장 잘 이해하는, 거울처럼 닮은 조합이에요.'],
      85  => ['찰떡궁합', '많은 부분에서 자연스럽게 통하는, 편안하고 안정적인 조합이에요.'],
      70  => ['잘 맞는 편', '비슷한 점과 다른 점이 적절히 섞여 서로에게 자극이 되는 조합이에요.'],
      55  => ['노력하면 좋아요', '차이가 꽤 있지만, 그만큼 서로에게 배울 점이 많은 조합이에요.'],
      40  => ['다르지만 매력적인 조합', '거의 정반대에 가깝지만, 서로의 빈틈을 채워주는 케미가 있어요.']
    }.freeze
  end

  # ── 16 유형 상세 페이지 ──────────────────────────────
  class TypePageGenerator < Generator
    safe true
    priority :normal

    def generate(site)
      types = MbtiUtil.load_json(site, '_data/types.json')
      Jekyll.logger.info "MbtiGenerator:", "유형 페이지 #{types.size}개 생성"
      types.each { |t| site.pages << TypePage.new(site, t, types) }
    end
  end

  class TypePage < Page
    def initialize(site, t, all_types)
      @site = site
      @base = site.source
      @dir  = "types/#{t['code'].downcase}"
      @name = 'index.html'
      self.process(@name)
      self.read_yaml(File.join(@base, '_layouts'), 'type.html')
      self.data.merge!(t)
      self.data['layout'] = 'type'
      self.data['title'] = "#{t['code']} 유형 특징 — #{t['nickname']} 성격·연애·직업"
      self.data['description'] = "#{t['code']}(#{t['nickname']}) 유형의 성격 특징, 강점과 약점, 연애 스타일, 어울리는 직업, 잘 맞는 유형까지 확인하세요."
      self.data['others'] = all_types.reject { |x| x['code'] == t['code'] }
    end
  end

  # ── 궁합 페이지 (16개 자기자신 + 120개 조합 = 136개) ──
  class CompatPageGenerator < Generator
    safe true
    priority :normal

    def generate(site)
      types = MbtiUtil.load_json(site, '_data/types.json').sort_by { |t| t['code'] }
      pairs = []
      types.each_with_index do |a, i|
        types.each_with_index do |b, j|
          next if j < i
          pairs << [a, b]
        end
      end
      Jekyll.logger.info "MbtiGenerator:", "궁합 페이지 #{pairs.size}개 생성"
      pairs.each { |a, b| site.pages << CompatPage.new(site, a, b) }
    end
  end

  class CompatPage < Page
    def initialize(site, t1, t2)
      @site = site
      @base = site.source
      slug = "#{t1['code'].downcase}-#{t2['code'].downcase}"
      @dir  = "compatibility/#{slug}"
      @name = 'index.html'
      self.process(@name)
      self.read_yaml(File.join(@base, '_layouts'), 'compat.html')

      c1 = t1['code'].chars
      c2 = t2['code'].chars
      shared_idx = (0..3).select { |i| c1[i] == c2[i] }
      diff_idx   = (0..3).reject { |i| c1[i] == c2[i] }
      score = [40 + shared_idx.size * 15, 100].min
      label, blurb = MbtiUtil::SCORE_LABEL[score]

      self.data.merge!(
        't1' => t1, 't2' => t2,
        'score' => score, 'scoreLabel' => label, 'scoreBlurb' => blurb,
        'sharedTraits' => shared_idx.map { |i| { 'letter' => c1[i], 'text' => MbtiUtil::AXIS_INFO[c1[i]] } },
        'diffTraits' => diff_idx.map { |i| { 'l1' => c1[i], 't1text' => MbtiUtil::AXIS_INFO[c1[i]], 'l2' => c2[i], 't2text' => MbtiUtil::AXIS_INFO[c2[i]] } }
      )
      self.data['layout'] = 'compat'
      self.data['title'] = "#{t1['code']}-#{t2['code']} 궁합 — #{t1['nickname']} × #{t2['nickname']}"
      self.data['description'] = "#{t1['code']}와 #{t2['code']}의 성격 궁합 지수와 연애·우정·직장에서의 케미를 확인하세요."
    end
  end
end
