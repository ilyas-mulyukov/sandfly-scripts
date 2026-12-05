-- Nekogram: кнопки сообщений — в Actions сообщения.
--
-- В каналах у каждого сообщения есть кнопка «Поделиться» (ImageButton с
-- описанием Share) — отдельная остановка свайпа посреди текста. У голосовых
-- сообщений к ней добавляется кнопка расшифровки. Скрипт убирает кнопки из
-- свайпа: «Поделиться» SandFly с версии 0.7.0 сам кладёт в Actions сообщения,
-- а расшифровку и комментарии скрипт добавляет туда же.
--
-- Дерево Nekogram: сообщение — это ViewGroup с focusable и действиями Reply,
-- Copy, Forward…; «Поделиться» и расшифровка лежат внутри него отдельными
-- элементами. Поэтому правила для Actions навешиваются на сообщение, у
-- которого внутри есть нужная кнопка: SandFly сначала ищет цель действия
-- внутри сообщения, в котором открыто меню, и попадает в его собственную
-- кнопку, а не в первую на экране.
--
-- Действия из всех подошедших правил складываются в один список. Поэтому
-- правила действий нельзя писать так, чтобы они пересекались, — «Поделиться»
-- задвоится. С версии 0.8 действия вообще не в правилах, а в хуке: только там
-- можно задать их порядок.
--
-- Версия 0.14: при открытии приложения фокус сразу встаёт на первый чат в
-- списке чатов — чтение начинается с него, а не с верхних панелей. Строка
-- чата узнаётся по действию «Предпросмотр чата», которое приложение отдаёт
-- строке: в открытом чате таких строк нет, поэтому там прыжок не делается и
-- отметку непрочитанных он не трогает.
--
-- Версия 0.12: подписи «группа» и «канал» в списке чатов снова на месте.
-- В 0.11 они скрывались правилами, но в списке чатов это оказалось лишним:
-- правила убраны, хук отметки непрочитанных и всё остальное не тронуты.
--
-- Версия 0.10: при открытии чата с непрочитанными фокус переходит на отметку
-- «Непрочитанные сообщения» — чтение начинается с первого непрочитанного.
-- Всё как в скрипте для Telegram 0.24: отметка ловится по изменениям экрана,
-- назад фокус не тянется, и в одном окне прыжок делается один раз. Nekogram —
-- форк Telegram, ячейка отметки и надпись в ней те же.
--
-- Версия 0.9.2: своего пункта «Поделиться» больше нет. SandFly 0.7.0 сам
-- кладёт кнопки сообщения в Actions, и рядом с кнопкой приложения появлялась
-- вторая такая же. Правило, скрывающее кнопку из свайпа, осталось: кнопка
-- остаётся в дереве, и действие SandFly продолжает её находить.
--
-- Версия 0.5: у правил скрытия расшифровки появился className = 'Button'.
-- В 0.4 они искали только textContains = 'асшифров', а текст самого сообщения
-- SandFly тоже считает текстом элемента — и сообщение целиком, где встречалось
-- слово «расшифровка», пропадало из свайпа. Отсюда пустой экран в чате, где
-- обсуждали расшифровку. Кнопка — это Button, поэтому ограничение по классу
-- оставляет правило только на ней. По той же причине и в действиях цель
-- ищется как Button, а не по одному тексту.
--
-- Надпись кнопки зависит и от языка, и от состояния: до расшифровки
-- «Открыть расшифровку», после — «Показать расшифровку» / «Скрыть расшифровку»,
-- в английском — Open Voice Transcription / Show transcript. Поэтому ищем по
-- обрывку слова, а не по точному тексту.
--
-- Версия 0.6: так же убрана кнопка комментариев под постом канала. В Nekogram
-- она не отдельный View, а виртуальный узел сообщения: класс android.widget.Button,
-- текст — «12 комментариев», «Оставить комментарий» или «Leave a comment» в
-- зависимости от числа и языка. Число в начале разное, поэтому ищем по корню
-- слова. В группах такой кнопки нет — правила там просто не срабатывают, так что
-- отдельной проверки «только каналы» не нужно.
--
-- Версия 0.9: пункт комментариев стоит выше действий приложения. В API 5 у
-- действия есть поле first = true — SandFly ставит такой пункт перед тем, что
-- приложение отдаёт через accessibility actions. Раньше порядок был жёсткий:
-- сначала всегда действия приложения, потом скрипта. «Поделиться» и
-- расшифровка остаются после действий приложения, как раньше; порядок между
-- нашими пунктами — как в списке хука. Старые версии SandFly поле не читают и
-- оставляют прежний порядок, так что скрипт грузится и там.
--
-- Версия 0.8: все пункты меню строит один хук, и комментарии в нём первые.
-- В канале главное действие — не «Ответить», а комментарии, поэтому пункт с
-- числом должен читаться сразу при открытии меню. Порядок действий из правил
-- правилами не задаётся: они складываются в том порядке, в каком подошли, и
-- хук оказывается после них. Один хук — один список, и в нём порядок наш.
--
-- Версия 0.7: число комментариев снова слышно. Пункт в Actions теперь строится
-- хуком sf.onActions: скрипт читает текст спрятанной кнопки и делает заголовок
-- «Комментарии, 2761». У правила заголовок постоянный, поэтому для счёта нужен
-- хук. Текст кнопки без числа («Прокомментировать», «Оставить комментарий»)
-- становится заголовком как есть — значит, комментариев ещё нет. Корень для
-- поиска — «оммент»: он ловит и «комментариев», и «Прокомментировать»;
-- в 0.6 было «омментар», и «Прокомментировать» проскакивало в свайп.

local manifest = {
  id = 'nekogram-message-actions',
  name = 'Nekogram — ilyas-mulyukov',
  version = '0.14',
  author = 'ilyas-mulyukov',
  minApiVersion = 2,
  testedApiVersion = 5,
  description = 'При открытии приложения ставит фокус на первый чат в списке чатов; при открытии чата переводит фокус на «Непрочитанные сообщения». Убирает «Поделиться», кнопку расшифровки и кнопку комментариев из свайпа по сообщениям Nekogram; расшифровка и комментарии — в Actions сообщения.',
  apps = { 'tw.nekomimi.nekogram' },
  permissions = { 'screen', 'speech', 'actions', 'input' },
  rules = {
    -- Скрываем сами кнопки: из свайпа они уходят, но остаются в дереве, так
    -- что действия ниже могут их нажать.
    {
      match = {
        className = 'ImageButton',
        contentDescription = 'Share',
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
        textContains = 'transcri',
        inside = { role = 'list' },
      },
      hide = true,
    },
    -- Кнопка комментариев под постом канала: Button, текст «12 комментариев»
    -- или «Оставить комментарий» / «Leave a comment».
    {
      match = {
        className = 'Button',
        textContains = 'оммент',
        inside = { role = 'list' },
      },
      hide = true,
    },
    {
      match = {
        className = 'Button',
        textContains = 'omment',
        inside = { role = 'list' },
      },
      hide = true,
    },

    -- Действия здесь не описаны: все они строятся хуком ниже, чтобы
    -- комментарии шли первыми. Скрытие кнопок — правила выше.
  },
}

-- Действия строятся хуком, а не правилами: у правила заголовок постоянный, а
-- числу комментариев нужен текст кнопки; и порядок пунктов задаётся только
-- списком, который вернул хук. Кнопки спрятаны из свайпа, но остаются в дереве,
-- так что run нажимает их внутри того же сообщения. Поле first = true ставит
-- пункт выше действий приложения; порядок между нашими пунктами — как в списке.
local COMMENT = {
  { className = 'Button', textContains = 'оммент' },
  { className = 'Button', textContains = 'omment' },
}
local TRANSCRIPT_RU = { className = 'Button', textContains = 'асшифров' }
local TRANSCRIPT_EN = { className = 'Button', textContains = 'transcri' }

local function find_first(item, queries)
  for _, query in ipairs(queries) do
    local found = item:find(query)
    if found then
      return found
    end
  end
  return nil
end

local function click_first(focused, queries)
  local target = find_first(focused, queries)
  if target then
    target:click()
  end
end

sf.onActions(function(item)
  -- Меню строится только для строки сообщения. Без этой проверки на любом
  -- контейнере, внутри которого есть хоть одна кнопка комментариев (список
  -- чата), появился бы пункт «Комментарии» ко всему экрану.
  if not item.focusable then
    return nil
  end

  local actions = {}

  -- 1. Комментарии — первым пунктом: в канале это главное действие, и число
  -- видно сразу, не открывая пост.
  local comment = find_first(item, COMMENT)
  if comment then
    local text = comment.text
    if not text or text == '' then
      text = comment.contentDescription or ''
    end
    -- «2761 комментарий» и «2 761 комментарий»: числа с пробелами, в том числе
    -- неразрывными (C2 A0).
    local count = text:match('^([%d][%d%s\194\160]*)')
    local title
    if count then
      count = count:gsub('[%s\194\160]+', '')
      title = 'Комментарии, ' .. count
    elseif text ~= '' then
      title = text
    else
      title = 'Комментарии'
    end
    actions[#actions + 1] = {
      title = title,
      first = true,
      run = function(focused)
        click_first(focused, COMMENT)
      end,
    }
  end

  -- 2. Расшифровка голосового.
  local transcript_ru = item:find(TRANSCRIPT_RU)
  if transcript_ru or item:find(TRANSCRIPT_EN) then
    actions[#actions + 1] = {
      title = transcript_ru and 'Показать расшифровку' or 'Show transcript',
      run = function(focused)
        click_first(focused, { TRANSCRIPT_RU, TRANSCRIPT_EN })
      end,
    }
  end

  if #actions == 0 then
    return nil
  end
  return actions
end)

-- Отметка непрочитанных. В чате с непрочитанными Nekogram вставляет в список
-- ячейку с надписью «Непрочитанные сообщения» (в английском — «Unread
-- Messages»). Пока список не прочитан, ячейки в дереве нет: она появляется,
-- когда чат раскладывает список. Хук ловит её появление по изменению экрана,
-- задача находит отметку и переводит на неё фокус — человек начинает чтение
-- с первого непрочитанного.
--
-- Изменение приходит от самой ячейки-контейнера, а надпись лежит в TextView
-- внутри неё, поэтому отметка ищется и в тексте элемента, и внутри него.
local UNREAD_RU = 'непрочитанные сообщения'
local UNREAD_EN = 'Unread Messages'
local UNREAD_MARKERS = {
  'епрочитанные сообщения', -- Непрочитанные / непрочитанные
  'nread Messages',
  'nread messages',
}

local function isUnreadMarker(text)
  if type(text) ~= 'string' then
    return false
  end
  for _, fragment in ipairs(UNREAD_MARKERS) do
    if text:find(fragment, 1, true) then
      return true
    end
  end
  return false
end

local function findUnreadMarker()
  return sf.screen.find({ textContains = UNREAD_RU })
      or sf.screen.find({ textContains = UNREAD_EN })
end

local function isUnreadChange(node)
  if isUnreadMarker(node.text) or isUnreadMarker(node.contentDescription) then
    return true
  end
  local count = node.childCount
  if count and count > 0 and count <= 4 then
    return node:find({ textContains = UNREAD_RU }) ~= nil
        or node:find({ textContains = UNREAD_EN }) ~= nil
  end
  return false
end

local function nowMs()
  if sf.clock then
    return sf.clock()
  end
  return os.time() * 1000
end

local unreadJumpPending = false
local unreadJumpAt = nil
local unreadJumpDone = false
local unreadJumpTitle = nil

local function windowTitle()
  local ok, app = pcall(sf.app)
  if ok and app and app.window then
    return app.window
  end
  return nil
end

-- В одном и том же окне прыгаем один раз. Название окна у чата — название
-- самого чата, поэтому другой чат отличим от того же самого. Название могло
-- смениться — значит, это уже другой чат, и прыгать снова можно.
local function alreadyJumped()
  if not unreadJumpDone then
    return false
  end
  local title = windowTitle()
  if title and unreadJumpTitle and title ~= unreadJumpTitle then
    unreadJumpDone = false
    return false
  end
  return title ~= nil and title == unreadJumpTitle
end

-- Фокус на отметке или ниже неё — человек уже читает с этого места. Назад не
-- тянем: после прочтения Nekogram пересобирает список, отметка приходит снова,
-- и фокус уезжал с прочитанного сообщения на «Непрочитанные сообщения».
local function focusAtOrBelow(marker)
  local focused = sf.screen.focused()
  if not focused then
    return false
  end
  local fb = focused.bounds
  local mb = marker.bounds
  if not fb or not mb or not fb.top or not mb.top then
    return false
  end
  return fb.top >= mb.top
end

sf.onContentChange(function(data)
  local node = data and data.node
  if not node or not isUnreadChange(node) then
    return
  end
  -- Одно и то же изменение приходит несколько раз: чаще раза в три секунды
  -- не пробуем.
  local now = nowMs()
  if unreadJumpPending or alreadyJumped() or (unreadJumpAt and now - unreadJumpAt < 3000) then
    return
  end
  unreadJumpPending = true
  sf.run(function()
    local marker = findUnreadMarker()
    -- Если ячейка ещё не разложена, ждём и пробуем ещё раз.
    for _ = 1, 2 do
      if marker then
        break
      end
      sf.sleep(250)
      marker = findUnreadMarker()
    end
    if marker and not focusAtOrBelow(marker) then
      marker:focus()
      unreadJumpAt = nowMs()
      unreadJumpDone = true
      unreadJumpTitle = windowTitle()
    end
    unreadJumpPending = false
  end)
end)

-- Фокус на первый чат при открытии приложения. Приложение открывается не сразу
-- на списке чатов, и список раскладывается не мгновенно, поэтому задача ждёт
-- появления строки чата и переводит на неё фокус. Строку отличает от всего
-- остального действие «Предпросмотр чата»: приложение отдаёт его именно строке
-- чата. В открытом чате строк с таким действием нет — значит, прыжок туда не
-- сработает и отметку непрочитанных он не тронет.
local CHAT_PREVIEW_FRAGMENTS = {
  'редпросмотр', -- Предпросмотр чата / предпросмотр
  'review',      -- Chat preview / Preview: «review» входит в оба написания
}

-- Поле действия — то таблица { id, label }, то просто текст: как в скрипте для
-- Telegram, проверяем оба вида.
local function actionLabel(action)
  if type(action) == 'table' then
    return action.label
  end
  return action
end

local function isChatRow(item)
  local actions = item.actions
  if not actions then
    return false
  end
  for _, action in ipairs(actions) do
    local label = actionLabel(action)
    if label then
      for _, fragment in ipairs(CHAT_PREVIEW_FRAGMENTS) do
        if label:find(fragment, 1, true) then
          return true
        end
      end
    end
  end
  return false
end

-- Первая строка чата в порядке чтения. Верхние панели (меню, поиск) и кнопка
-- нового сообщения действием предпросмотра не обладают, поэтому пропускаются.
local function firstChatRow()
  for _, query in ipairs({ { focusable = true }, { clickable = true } }) do
    for _, item in ipairs(sf.screen.findAll(query, 100)) do
      if isChatRow(item) then
        return item
      end
    end
  end
  return nil
end

local chatJumpDone = false

local function focusFirstChat()
  if chatJumpDone then
    return true
  end
  local row = firstChatRow()
  if not row then
    return false
  end
  row:focus()
  chatJumpDone = true
  return true
end

sf.onAppEnter(function()
  chatJumpDone = false
  sf.run(function()
    for _ = 1, 10 do
      if focusFirstChat() then
        return
      end
      sf.sleep(200)
    end
  end)
end)

print('Nekogram: первый чат в фокусе, кнопки сообщений в Actions, версия 0.14 загружена')
