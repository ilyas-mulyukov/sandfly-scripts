-- Telegram (официальный): действия сообщения.
--
-- В Nekogram у сообщения уже был список Actions, и скрипт только добавлял в
-- него две кнопки. В официальном Telegram списка нет: у сообщения есть одно
-- действие «Параметры сообщения», а ответ, копирование, пересылка и
-- «Поделиться» лежат в меню, которое оно открывает.
--
-- Дерево экрана показало, что не всё так просто:
--   * у голосового сообщения внутри есть кнопка Button «Показать расшифровку
--     звука», а у некоторых сообщений — ImageButton с описанием «Поделиться».
--     Обе нажимаются напрямую, без меню параметров. Их скрипт прячет из свайпа
--     и переносит в Actions сообщения обычными правилами.
--   * «Ответить», «Скопировать» и «Переслать» в дереве сообщения не лежат —
--     это только пункты меню параметров. Для них правило не годится: у правила
--     один клик по уже видимому элементу. Поэтому их добавляет sf.onActions:
--     его run вызывается с сообщением, открывает меню и может ждать, пока оно
--     появится.
--
-- Надписи меню зависят от языка, поэтому каждый пункт ищется по нескольким
-- вариантам: сначала точный текст, потом обрывок слова. Меню — отдельное окно
-- поверх экрана, поэтому поиск идёт и по активному окну, и по остальным.

local manifest = {
  id = 'telegram-message-actions',
  name = 'Telegram: действия сообщения в Actions',
  version = '0.3',
  author = 'Ильяс',
  minApiVersion = 2,
  testedApiVersion = 3,
  description = 'Добавляет сообщению действия «Ответить», «Копировать», «Переслать», «Закрепить», «Удалить», «Поделиться» и «Показать расшифровку» в порядке меню параметров. Расшифровка и «Поделиться» нажимаются сразу, остальные — через меню, которое скрипт открывает и закрывает сам.',
  apps = {
    'org.telegram.messenger',
    'org.telegram.messenger.web',
    'org.telegram.messenger.beta',
    'ir.codelighthouse.telegram.beta',
  },
  permissions = { 'screen', 'speech', 'actions', 'input' },
  rules = {
    -- Обе кнопки уходят из свайпа: остаются в дереве и переезжают в Actions.
    -- Только Button: иначе правило задевает само сообщение, в тексте которого
    -- встретилось слово «расшифровка».
    {
      match = {
        className = 'Button',
        textContains = 'асшифров',
        inside = { role = 'list' },
      },
      hide = true,
    },
    {
      match = {
        className = 'Button',
        textContains = 'ranscri',
        inside = { role = 'list' },
      },
      hide = true,
    },
    {
      match = {
        className = 'ImageButton',
        contentDescription = 'Поделиться',
        inside = { role = 'list' },
      },
      hide = true,
    },
    {
      match = {
        className = 'ImageButton',
        contentDescription = 'Share',
        inside = { role = 'list' },
      },
      hide = true,
    },

    -- Расшифровка: кнопка лежит прямо в сообщении, жмём её без меню.
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'Button', textContains = 'асшифров' },
      },
      actions = {
        { title = 'Показать расшифровку', click = { className = 'Button', textContains = 'асшифров' } },
      },
    },
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'Button', textContains = 'ranscri' },
      },
      actions = {
        { title = 'Показать расшифровку', click = { className = 'Button', textContains = 'ranscri' } },
      },
    },

    -- «Поделиться»: она есть не у каждого сообщения, поэтому правило сработает
    -- только там, где кнопка действительно есть.
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'ImageButton', contentDescription = 'Поделиться' },
      },
      actions = {
        { title = 'Поделиться', click = { className = 'ImageButton', contentDescription = 'Поделиться' } },
      },
    },
    {
      match = {
        className = 'ViewGroup',
        focusable = true,
        has = { className = 'ImageButton', contentDescription = 'Share' },
      },
      actions = {
        { title = 'Поделиться', click = { className = 'ImageButton', contentDescription = 'Share' } },
      },
    },
  },
}

local MENU_TIMEOUT = 3000
local STEP = 150

-- По этим обрывкам узнаётся действие «Параметры сообщения» в Actions.
local OPTIONS_FRAGMENTS = {
  'Параметры сообщения',
  'Message options',
  'араметры сообщ',
  'Действия с сообщ',
  'ействия с сообщ',
}

-- Действие в списке действий может быть строкой или таблицей { id, label }.
local function actionLabel(action)
  if type(action) == 'table' then
    return action.label
  end
  return action
end

local function findOptionAction(item)
  local actions = item.actions
  if not actions then
    return nil
  end
  for _, action in ipairs(actions) do
    local label = actionLabel(action)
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
  return item ~= nil and findOptionAction(item) ~= nil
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
local PIN = {
  exact = { 'Закрепить', 'Открепить', 'Pin', 'Unpin' },
  fragments = { 'акрепить', 'ткрепить' },
}
local DELETE = {
  exact = { 'Удалить', 'Delete' },
  fragments = { 'далить', 'elete' },
}

-- Порядок как в меню параметров сообщения: Ответить, Копировать, Переслать,
-- Закрепить, Удалить. Список возвращается в этом порядке, SandFly добавляет
-- его пункты друг за другом.
sf.onActions(function(item)
  if not isMessage(item) then
    return nil
  end
  return {
    { title = 'Ответить', run = function(it) runMenuAction(it, 'Ответить', REPLY) end },
    { title = 'Копировать', run = function(it) runMenuAction(it, 'Копировать', COPY) end },
    { title = 'Переслать', run = function(it) runMenuAction(it, 'Переслать', FORWARD) end },
    { title = 'Закрепить', run = function(it) runMenuAction(it, 'Закрепить', PIN) end },
    { title = 'Удалить', run = function(it) runMenuAction(it, 'Удалить', DELETE) end },
  }
end)

print('Telegram: действия сообщения в Actions, версия 0.3 загружена')
