-- Telegram (официальный): «Ответить», «Скопировать», «Переслать»,
-- «Поделиться» и «Показать расшифровку» — прямо в Actions сообщения.
--
-- В Nekogram у сообщения уже был список Actions, и скрипт только добавлял в
-- него две кнопки. В официальном Telegram такого списка нет: у сообщения есть
-- одно действие «Параметры сообщения», а ответ, копирование, пересылка и
-- «Поделиться» лежат в меню, которое оно открывает. Здесь каждый пункт меню
-- становится отдельным действием: скрипт сам открывает меню параметров и
-- нажимает в нём нужный пункт.
--
-- Цель появляется только после открытия меню, поэтому правила с actions тут не
-- годятся: у правила один клик по уже видимому элементу. Actions строит
-- sf.onActions — его run вызывается с сообщением и может ждать, пока меню
-- откроется.
--
-- Надписи меню зависят от языка, поэтому каждый пункт ищется по нескольким
-- вариантам: сначала точный текст, потом обрывок слова. Меню — отдельное окно
-- поверх экрана, поэтому поиск идёт и по активному окну, и по остальным.

local manifest = {
  id = 'telegram-message-actions',
  name = 'Telegram: действия сообщения в Actions',
  version = '0.1',
  author = 'Ильяс',
  minApiVersion = 3,
  testedApiVersion = 3,
  description = 'Добавляет сообщению действия «Ответить», «Скопировать», «Переслать», «Поделиться» и «Показать расшифровку»: скрипт сам открывает меню параметров сообщения и нажимает нужный пункт.',
  apps = { 'org.telegram.messenger' },
  permissions = { 'screen', 'speech', 'actions', 'input' },
}

local MENU_TIMEOUT = 3000
local STEP = 150

-- По этим обрывкам узнаётся действие «Параметры сообщения» в Actions.
local OPTIONS_FRAGMENTS = {
  'Message options',
  'Параметры сообщения',
  'араметры сообщ',
  'Действия с сообщ',
  'ействия с сообщ',
}

local function findOptionAction(item)
  local actions = item.actions
  if not actions then
    return nil
  end
  for _, action in ipairs(actions) do
    local label = action.label
    if label then
      for _, fragment in ipairs(OPTIONS_FRAGMENTS) do
        if label:find(fragment, 1, true) then
          return label
        end
      end
    end
  end
  return nil
end

local function isMessage(item)
  if not item then
    return false
  end
  local class = item.className
  if class and class:find('MessageCell', 1, true) then
    return true
  end
  return findOptionAction(item) ~= nil
end

-- Поиск в активном окне, а если там нет — во всех остальных окнах: меню
-- параметров живёт в отдельном окне поверх чата.
local function search(query)
  local found = sf.screen.find(query)
  if found then
    return found
  end
  local windows = sf.screen.windows()
  if windows then
    for _, window in ipairs(windows) do
      if window.root then
        found = window.root:find(query)
        if found then
          return found
        end
      end
    end
  end
  return nil
end

local function waitForQueries(queries, timeout)
  local waited = 0
  while true do
    for _, query in ipairs(queries) do
      local found = search(query)
      if found then
        return found
      end
    end
    if waited >= (timeout or MENU_TIMEOUT) then
      return nil
    end
    sf.sleep(STEP)
    waited = waited + STEP
  end
end

local function findMenuItem(variants, timeout)
  local exact = {}
  for _, text in ipairs(variants.exact) do
    exact[#exact + 1] = { text = text }
  end
  local found = waitForQueries(exact, timeout)
  if found then
    return found
  end
  local loose = {}
  for _, text in ipairs(variants.fragments) do
    loose[#loose + 1] = { textContains = text }
  end
  return waitForQueries(loose, 1200)
end

-- Открывает меню параметров сообщения.
local function openMenu(item)
  local label = findOptionAction(item)
  if label and item:perform(label) then
    return true
  end
  -- Запасной путь: кнопка с многоточием, если она есть в самом сообщении.
  local more = item:find({ contentDescription = 'More options' })
    or item:find({ contentDescription = 'Параметры' })
    or item:find({ contentDescription = 'Ещё' })
  if more then
    more:click()
    return true
  end
  return false
end

local function press(item)
  if not item:click() then
    item:tap()
  end
end

local function runMenuAction(item, title, variants)
  -- Экран мог измениться, пока открыто меню; обновляем сообщение, если оно ещё
  -- доступно, и не падаем, если нет.
  pcall(function()
    item:refresh()
  end)
  if not openMenu(item) then
    sf.speak('Не удалось открыть меню сообщения')
    return
  end
  local target = findMenuItem(variants, MENU_TIMEOUT)
  if not target then
    sf.speak('В меню нет пункта «' .. title .. '»')
    return
  end
  press(target)
end

local REPLY = {
  exact = { 'Ответить', 'Reply' },
  fragments = { 'тветить', 'eply' },
}
local COPY = {
  exact = { 'Копировать', 'Скопировать', 'Copy' },
  fragments = { 'пировать', 'opy' },
}
local FORWARD = {
  exact = { 'Переслать', 'Forward' },
  fragments = { 'ереслать', 'orward' },
}
local SHARE = {
  exact = { 'Поделиться', 'Share' },
  fragments = { 'оделиться', 'hare' },
}
local TRANSCRIBE = {
  exact = { 'Расшифровать', 'Расшифровка', 'Транскрибировать', 'Transcribe' },
  fragments = { 'асшифров', 'ранскриб', 'ranscri' },
}

sf.onActions(function(item)
  if not isMessage(item) then
    return nil
  end
  return {
    { title = 'Ответить', run = function(it) runMenuAction(it, 'Ответить', REPLY) end },
    { title = 'Скопировать', run = function(it) runMenuAction(it, 'Скопировать', COPY) end },
    { title = 'Переслать', run = function(it) runMenuAction(it, 'Переслать', FORWARD) end },
    { title = 'Поделиться', run = function(it) runMenuAction(it, 'Поделиться', SHARE) end },
    { title = 'Показать расшифровку', run = function(it) runMenuAction(it, 'Показать расшифровку', TRANSCRIBE) end },
  }
end)

print('Telegram: действия сообщения в Actions, версия 0.1 загружена')
