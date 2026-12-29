# MM Rangers Presets Mod | Pokemon Rejuvenation V14 | Back up your save before use.
# Plain data in PokemonGlobalMetadata. No additional save-file classes.
module MMRangerPresets
  extend self
  def db
    d = $PokemonGlobal.instance_variable_get(:@mm_ranger_presets_v1)
    return d if d
    $PokemonGlobal.instance_variable_set(:@mm_ranger_presets_v1, { sets: {}, auto: {} })
  end

  def key(p)
    [p.trainerID, p.personalID, p.species, p.form]
  end

  def allowed?(party)
    $Trainer && $PokemonGlobal && $PokemonBag && party.equal?($Trainer.party) &&
      !(defined?($game_temp) && $game_temp && $game_temp.respond_to?(:in_battle) && $game_temp.in_battle) &&
      !(respond_to?(:hasActiveRentalTeam?, true) && hasActiveRentalTeam?)
  end

  def validate(p)
    raise "Eggs, mail, Shadow and transformed Pokemon are unsupported." if p.isEgg? || p.mail ||
      (p.respond_to?(:isShadow?) && p.isShadow?) || p.isMega? || p.originalAbility || p.originalForm
    raise "Unequip the Intercept-Z first." if p.item == :INTERCEPTZ
  end

  def maximize(list)
    list.each do |m|
      next if !m || m.ppup >= 3 || m.maxpp <= 1
      spent = m.totalpp - m.pp
      m.ppup = 3
      m.pp = (m.totalpp - spent).clamp(0, m.totalpp)
    end
  end

  def auto(p, list)
    return unless list && defined?($PokemonGlobal) && $PokemonGlobal && defined?($Trainer) && $Trainer
    d = $PokemonGlobal.instance_variable_get(:@mm_ranger_presets_v1)
    return unless d && d[:auto][key(p)] && $Trainer.party && $Trainer.party.any? { |q| q.equal?(p) }
    maximize(list)
  end

  # Read actual party data, never battle-modified abilities or stats.
  def capture(group)
    result = {}
    group.each do |p|
      validate(p)
      raise "Duplicate Pokemon identity." if result.key?(key(p))
      result[key(p)] = { ev: p.ev.dup, nature: p.nature, ability: p.ability, item: p.item,
        moves: p.moves.compact.map { |m| [m.move, m.ppup] } }
    end
    result
  end

  def prepare(p, set)
    validate(p)
    raise "Invalid EVs." unless set[:ev].size == 6 && set[:ev].all? { |v| (0..252).include?(v) } && set[:ev].sum <= 510
    raise "Unknown nature." unless $cache.natures[set[:nature]]
    raise "Unknown ability." unless p.getAbilityList.include?(set[:ability]) || set[:ability] == p.ability
    raise "Invalid move count." unless set[:moves].size.between?(1,4)
    raise "Unknown item. Check your installed mods." if set[:item] && !$cache.items[set[:item]]
    old = p.moves.compact
    set[:moves].map do |id, ups|
      raise "Unknown move: #{id}" unless $cache.moves[id]
      m = PBMove.new(id)
      prev = old.find { |v| v.move == id }
      m.ppup = [ups, prev ? prev.ppup : 0].max.clamp(0,3)
      m.pp = m.totalpp
      maximize([m]) if db[:auto][key(p)]
      m.pp = (m.totalpp - (prev.totalpp - prev.pp)).clamp(0,m.totalpp) if prev
      m
    end
  end

  def apply(group, plan, undo = true)
    raise "Preset requires the same individuals and forms." unless group.size == plan.size && group.all? { |p| plan.key?(key(p)) }
    before = capture(group)
    delta = Hash.new(0)
    ready = group.map do |p|
      set = plan.fetch(key(p))
      held = set[:item]
      if p.item != held
        delta[p.item] += 1 if p.item && !pbIsZCrystal?(p.item)
        if held && pbIsZCrystal?(held)
          raise "Missing Z-Crystal: #{held}" unless $PokemonBag.pbQuantity(held) > 0
        elsif held
          delta[held] -= 1
        end
      end
      [p, set, prepare(p, set)]
    end
    delta.delete_if { |_,n| n == 0 }
    delta.each do |id,n|
      after = $PokemonBag.pbQuantity(id) + n
      raise "Missing #{id}. Check the bag or another holder." if after < 0
      raise "Bag stack full: #{id}" if after > BAGMAXPERSLOT
    end
    # Back up mutable bag data and individual fields before changing anything.
    bag_copy = Marshal.dump([:@contents, :@pockets, :@registeredItems].map { |v| [v, $PokemonBag.instance_variable_get(v)] })
    copies = group.map { |p| Marshal.dump(p) }
    begin
      delta.each do |id,n|
        expected = $PokemonBag.pbQuantity(id) + n
        n > 0 ? $PokemonBag.pbStoreItem(id,n) : $PokemonBag.pbDeleteItem(id,-n)
        raise "Could not transfer #{id}." unless $PokemonBag.pbQuantity(id) == expected
      end
      ready.each do |p,set,moves|
        identity = key(p)
        oldhp = p.hp
        p.ev = set[:ev].dup
        p.natureflag = set[:nature]
        p.setAbility(set[:ability])
        p.moves = moves
        p.setItem(set[:item])
        p.checksAfterItemChange
        p.calcStats
        raise "This item changes form. Equip it manually." if key(p) != identity
        p.hp = [oldhp, p.totalhp].min if p.hp != [oldhp, p.totalhp].min
      end
    rescue StandardError
      Marshal.load(bag_copy).each { |k,v| $PokemonBag.instance_variable_set(k,v) }
      group.zip(copies).each do |p,blob|
        orig = Marshal.load(blob)
        (p.instance_variables - orig.instance_variables).each { |v| p.remove_instance_variable(v) }
        orig.instance_variables.each { |v| p.instance_variable_set(v, orig.instance_variable_get(v)) }
      end
      raise
    end
    db[:undo] = undo ? before : nil
  end

  CURRENT = "Current".freeze

  # A lineup is an unordered collection of specific individuals and forms.
  def bucket_for(group, scope)
    ids = group.map { |q| key(q) }.sort_by { |v| v.inspect }
    bucket = (db[:sets][[scope,ids]] ||= {})
    bucket[CURRENT] ||= capture(group)
    bucket
  end

  def equip(screen,group,name,plan)
    have = Hash.new(0)
    group.each { |q| have[q.item] += 1 if q.item }
    missing = []
    plan.each_value do |s|
      id = s[:item]
      next unless id
      raise "Item #{id} not registered. Check your mods." unless $cache.items[id]
      next if pbIsZCrystal?(id)
      have[id] -= 1
      missing << id if have[id] + $PokemonBag.pbQuantity(id) < 0
    end
    if missing.any?
      return unless screen.pbConfirm("Missing #{missing.uniq.join(', ')}. Keep ALL current held items and load the other changes?")
      plan = plan.to_h { |id,s| [id, s.merge(item: group.find { |q| key(q)==id }.item)] }
    end
    apply(group,plan)
    screen.pbDisplay("Loaded #{name}. Held items unchanged.") if missing.any?
  end

  def menu(screen,party,index)
    return unless allowed?(party)
    p = party.fetch(index)
    # A party with an egg or another unsupported member can still use singles.
    team = nil
    begin
      team = bucket_for(party, 1)
    rescue StandardError => err
      reason = err.message
    end
    scope = screen.pbShowCommands("MM Rangers Presets", [p.name.to_s, "Whole party", "Undo last load", "Cancel"])
    return unless (0..2).include?(scope)
    if scope == 2
      plan = db[:undo]
      return screen.pbDisplay("No load to undo.") unless plan
      group = party.select { |q| plan.key?(key(q)) }
      apply(group, plan, false) if screen.pbConfirm("Restore the previous builds?")
      return
    end
    group = scope == 0 ? [p] : party
    ids = group.map { |q| key(q) }.sort_by { |v| v.inspect }
    raise reason if scope == 1 && !team
    bucket = scope == 1 ? team : bucket_for(group, 0)
    on = ids.all? { |id| db[:auto][id] }
    opts = ["Load", "Save current", "Auto PP Max: #{on ? 'ON' : 'OFF'}", "Delete custom", "Restore All PP"]
    action = screen.pbShowCommands("Choose an action.", opts + ["Cancel"])
    return unless action >= 0 && action < opts.size
    if action == 4
      group.each { |q| validate(q) }
      group.each { |q| q.healPP } if screen.pbConfirm("Refill all current PP for this selection?")
      return
    end
    if action == 2
      group.each { |q| validate(q) }
      return unless screen.pbConfirm(on ? "Stop automatic boosts? Existing PP Ups stay." : "Maximize PP Ups now and on future moves?")
      group.each do |q|
        db[:auto][key(q)] = !on
        maximize(q.moves) unless on
      end
      return
    end
    custom = bucket.keys.sort - [CURRENT]
    names = [CURRENT] + custom
    if action == 1
      i = screen.pbShowCommands("Save as...", ["New name"] + names + ["Cancel"])
      return unless (0..names.size).include?(i)
      name = i.zero? ? pbEnterText("Preset name", 0, 18).to_s.strip : names[i-1]
      return if name.empty?
      name = CURRENT if name.casecmp(CURRENT) == 0
      return if bucket.key?(name) && !screen.pbConfirm("Overwrite #{name} for this selection?")
      bucket[name] = capture(group)
      screen.pbDisplay("Recorded #{name}. Save your game to keep it.")
      return
    end
    names = custom if action == 3
    return screen.pbDisplay("No custom presets to delete. Current is protected.") if names.empty?
    i = screen.pbShowCommands("Choose a preset.", names + ["Cancel"])
    return unless i >= 0 && i < names.size
    name = names[i]
    if action == 0
      equip(screen,group,name,bucket.fetch(name)) if screen.pbConfirm("Load #{name} for #{group.size} Pokemon?")
    elsif screen.pbConfirm("Delete #{name}?")
      bucket.delete(name)
    end
  rescue StandardError => e
    screen.pbDisplay("MM Rangers Presets: #{e.message}")
  ensure
    screen.pbRefresh
  end

  module PPReader
    def moves
      list = super
      MMRangerPresets.auto(self,list)
      list
    end
    def pbLearnMoveAtIndex(*args, **kw)
      result = super
      MMRangerPresets.auto(self, @moves)
      result
    end
    def pbLearnMove(*args, **kw)
      result = super
      MMRangerPresets.auto(self, @moves)
      result
    end
  end
end

PokeBattle_Pokemon.prepend(MMRangerPresets::PPReader) unless PokeBattle_Pokemon.ancestors.include?(MMRangerPresets::PPReader)
MenuHandlers.add(:party_menu, :mm_ranger_presets,
  name: proc { |*args| "MM Rangers Presets" }, order: 25,
  condition: proc { |screen, party, i| MMRangerPresets.allowed?(party) && !party[i].isEgg? },
  effect: proc { |screen, party, i| MMRangerPresets.menu(screen,party,i); nil })
