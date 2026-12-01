-- Telegram: отладка отметки непрочитанных.
--
-- Временный скрипт рядом с основным. Он ничего не меняет, только говорит, что
-- видит при открытии чата: пришло ли изменение экрана с отметкой, нашлась ли
-- отметка поиском и перевёлся ли на неё фокус. По его словам видно, какой шаг
-- не срабатывает.
--
-- Что слушать при открытии чата с непрочитанными:
--   «Окно: …» — пришло событие смены окна;
--   «Один. Изменение отметки: …» — пришло изменение экрана с надписью отметки;
--   «Один. Изменение списка без отметки» — событие пришло, но от списка, без надписи;
--   «Два. Отметка на экране: …» или «Два. Отметки на экране нет» — поиск;
--   «Три. Фокус переведён» — фокус переставлен.

local manifest = {
  id = 'telegram-unread-debug',
  name = 'Telegram: отладка отметки непрочитанных',
  version = '0.1',
  author = 'Ильяс',
  minApiVersion = 2,
  testedApiVersion = 6,
  description = 'Временный скрипт для проверки перехода фокуса на отметку непрочитанных: говорит, что видит при открытии чата.',
  apps = {
    'org.telegram.messenger',
    'org.telegram.messenger.web',
    'org.telegram.messenger.beta',
    'ir.codelighthouse.telegram.beta',
  },
  permissions = { 'screen', 'speech', 'actions' },
}

local RU = 'непрочитанные сообщения'
local EN = 'Unread Messages'
local MARKERS = { 'епрочитанные сообщения', 'nread Messages', 'nread messages' }

local function has(text)
  if type(text) ~= 'string' then
    return false
  end
  for _, fragment in ipairs(MARKERS) do
    if text:find(fragment, 1, true) then
      return true
    end
  end
  return false
end

local function findMarker()
  return sf.screen.find({ textContains = RU })
      or sf.screen.find({ textContains = EN })
end

local function nowMs()
  if sf.clock then
    return sf.clock()
  end
  return os.time() * 1000
end

local lastSpoke = nil

sf.onContentChange(function(data)
  local node = data and data.node
  if not node then
    return
  end
  local found = has(node.text) or has(node.contentDescription)
  if not found and node.childCount and node.childCount > 0 and node.childCount <= 4 then
    found = node:find({ textContains = RU }) ~= nil
        or node:find({ textContains = EN }) ~= nil
  end
  local isList = type(node.className) == 'string'
      and node.className:find('RecyclerView', 1, true) ~= nil
  if not found and not isList then
    return
  end
  local now = nowMs()
  if lastSpoke and now - lastSpoke < 2000 then
    return
  end
  lastSpoke = now
  if not found then
    sf.speak('Один. Изменение списка без отметки')
    return
  end
  sf.speak('Один. Изменение отметки: ' .. tostring(node.className))
  sf.run(function()
    local marker = findMarker()
    if not marker then
      sf.speak('Два. Отметки на экране нет')
      return
    end
    sf.speak('Два. Отметка на экране: ' .. tostring(marker.className))
    marker:focus()
    sf.speak('Три. Фокус переведён')
  end)
end)

sf.onWindowChange(function(info)
  if not info then
    return
  end
  sf.speak('Окно: ' .. tostring(info.window))
  sf.run(function()
    sf.sleep(300)
    local marker = findMarker()
    sf.speak(marker and 'Отметка есть' or 'Отметки нет')
  end)
end)

print('Telegram: отладка отметки непрочитанных загружена')
