-- Telegram (официальный): проверка полосы выбора, версия 2.
--
-- Скрипт нужен на один тест. Он делает то же удержание чата, что и основной
-- скрипт, и говорит вслух, что после этого видит в дереве экрана: открылся ли
-- режим выбора, сколько кнопок-картинок находится разными способами, как они
-- подписаны и каким запросом «В архив» находится, а каким нет. По этим числам
-- видно, где именно ломается поиск. Действий с чатом не выполняет.

local manifest = {
  id = 'telegram-bar-debug',
  name = 'Telegram: проверка полосы выбора',
  version = '0.2',
  author = 'Ильяс',
  minApiVersion = 2,
  testedApiVersion = 5,
  description = 'Диагностика: удерживает строку чата и сообщает, открылся ли режим выбора, сколько кнопок-картинок видно в дереве экрана, как они подписаны и каким запросом находится «В архив». Действий с чатом не выполняет.',
  apps = {
    'org.telegram.messenger',
    'org.telegram.messenger.web',
    'org.telegram.messenger.beta',
    'ir.codelighthouse.telegram.beta',
  },
  permissions = { 'screen', 'speech', 'actions', 'input' },
}

local function label(node)
  local text = ''
  pcall(function()
    if type(node.contentDescription) == 'string' then
      text = node.contentDescription
    end
    if text == '' and type(node.text) == 'string' then
      text = node.text
    end
  end)
  return text
end

-- Возвращает найденные узлы или пустую таблицу. Ошибку поиска отмечает
-- отдельно: по ней видно, что запрос вообще не выполнился.
local function collect(fn)
  local ok, found = pcall(fn)
  if not ok then
    return {}, 'ошибка'
  end
  if type(found) ~= 'table' then
    return {}, 'не таблица'
  end
  return found, nil
end

local function labelsOf(nodes)
  local out = {}
  for _, node in ipairs(nodes) do
    local text = label(node)
    if text ~= '' then
      out[#out + 1] = text
    end
  end
  return table.concat(out, ', ')
end

local function yesNo(ok, node)
  if not ok then
    return 'ошибка'
  end
  if node then
    return 'да'
  end
  return 'нет'
end

local function check(item)
  sf.speak('Проверка полосы, версия два. Удерживаю чат')
  pcall(function()
    item:longClick()
  end)
  sf.sleep(1500)

  -- Режим выбора: строка чата становится флажком.
  local okCheck, checkbox = pcall(function()
    return sf.screen.find({ className = 'CheckBox' })
  end)
  sf.speak('Режим выбора: ' .. yesNo(okCheck, checkbox))

  -- Работает ли перебор узлов вообще: все кликабельные на экране.
  local clickable, clickableNote = collect(function()
    return sf.screen.findAll({ clickable = true }, 60)
  end)
  sf.speak('Кликабельных всего: ' .. #clickable .. (clickableNote and (', ' .. clickableNote) or ''))

  -- Кнопки-картинки: короткое имя класса и полное.
  local short, shortNote = collect(function()
    return sf.screen.findAll({ className = 'ImageButton' }, 24)
  end)
  local full = collect(function()
    return sf.screen.findAll({ className = 'android.widget.ImageButton' }, 24)
  end)
  sf.speak('Кнопок-картинок, короткое имя: ' .. #short
    .. (shortNote and (', ' .. shortNote) or '')
    .. ', полное имя: ' .. #full)
  sf.speak('Подписи кнопок: ' .. ((labelsOf(short) ~= '' and labelsOf(short)) or 'нет'))

  -- «В архив» разными запросами.
  local queries = {
    { 'описание', { contentDescription = 'В архив' } },
    { 'текст', { text = 'В архив' } },
    { 'description', { description = 'В архив' } },
    { 'вхождение', { textContains = 'архив' } },
  }
  local parts = {}
  for _, pair in ipairs(queries) do
    local ok, node = pcall(function()
      return sf.screen.find(pair[2])
    end)
    parts[#parts + 1] = pair[1] .. ': ' .. yesNo(ok, node)
  end
  sf.speak('В архив, ' .. table.concat(parts, ', '))

  -- Окна: полоса может жить в отдельном окне.
  local okWin, windows = pcall(function()
    return sf.screen.windows()
  end)
  local count, inWindows = 0, {}
  if okWin and type(windows) == 'table' then
    for _, window in ipairs(windows) do
      count = count + 1
      pcall(function()
        local nodes = window.root:findAll({ className = 'ImageButton' }, 24)
        if type(nodes) == 'table' then
          for _, node in ipairs(nodes) do
            local text = label(node)
            if text ~= '' then
              inWindows[#inWindows + 1] = text
            end
          end
        end
      end)
    end
  end
  sf.speak('Окон: ' .. count .. '. Кнопок в окнах: ' .. (table.concat(inWindows, ', ') ~= '' and table.concat(inWindows, ', ') or 'нет'))
  sf.speak('Проверка закончена')
end

sf.onActions(function(item)
  if item == nil or type(item.contentDescription) ~= 'string' then
    return nil
  end
  if not item.contentDescription:find('Получено', 1, true) then
    return nil
  end
  return {
    {
      title = 'Проверить полосу',
      run = function()
        check(item)
      end,
    },
  }
end)

print('Telegram: проверка полосы выбора, версия 0.2 загружена')
