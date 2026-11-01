local M = {}

-- Настройки UI для работы с базами данных через vim-dadbod.
M.config = function()
  -- Включает иконки и справку в интерфейсе vim-dadbod.
  vim.g.db_ui_use_nerd_fonts = 1
  vim.g.db_ui_show_help = 1
  vim.g.db_ui_save_location = vim.fn.stdpath "data" .. "/dadbod"
  vim.g.db_ui_execute_on_save = 0

  -- Базовые локальные подключения. Их можно переопределить или добавить свои через :DBUIAddConnection.
  vim.g.dbs = {
    local_postgres = "postgres://localhost/postgres",
    local_mysql = "mysql://root@localhost/",
  }

  vim.cmd [[
    let g:dadbod_completion = 1
  ]]

  local function default_postgres_url()
    return vim.b.db or vim.g.dbs.local_postgres or "postgres://localhost/postgres"
  end

  local function postgres_connection_arg(arg)
    return arg ~= "" and arg or default_postgres_url()
  end

  local function send(command)
    require("nvterm.terminal").send(command, "horizontal")
  end

  local function run_psql(connection, sql, on_done)
    return vim.system({
      "psql",
      connection,
      "-X",
      "-w",
      "-t",
      "-A",
      "-F",
      "\t",
      "-P",
      "pager=off",
      "-v",
      "ON_ERROR_STOP=1",
      "-c",
      sql,
    }, {
      text = true,
      env = {
        PGCONNECT_TIMEOUT = "5",
      },
    }, function(result)
      vim.schedule(function()
        if result.code ~= 0 then
          on_done(nil, (result.stderr and result.stderr ~= "" and result.stderr) or "psql command failed")
          return
        end

        on_done(vim.split(vim.trim(result.stdout or ""), "\n", { plain = true, trimempty = true }))
      end)
    end)
  end

  local function parse_tsv(lines, expected_fields)
    local rows = {}

    for _, line in ipairs(lines) do
      local fields = vim.split(line, "\t", { plain = true })
      if #fields == expected_fields then
        table.insert(rows, fields)
      end
    end

    return rows
  end

  local function entity_alias(schema_name, table_name)
    return (schema_name .. "_" .. table_name):gsub("[^%w_]", "_")
  end

  local function schema_diagram_basename(connection)
    local name = connection
      :gsub("^%w+://", "")
      :gsub("[/?#].*$", "")
      :gsub("[^%w._-]", "_")

    if name == "" then
      name = "postgres"
    end

    return "schema-" .. name
  end

  local function build_postgres_schema_puml(column_lines, relation_lines)
    local columns_sql = [[
      SELECT
        n.nspname,
        c.relname,
        a.attname,
        pg_catalog.format_type(a.atttypid, a.atttypmod),
        EXISTS (
          SELECT 1
          FROM pg_constraint pk
          WHERE pk.conrelid = c.oid
            AND pk.contype = 'p'
            AND a.attnum = ANY (pk.conkey)
        )::int
      FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      JOIN pg_attribute a ON a.attrelid = c.oid
      WHERE c.relkind IN ('r', 'p')
        AND a.attnum > 0
        AND NOT a.attisdropped
        AND n.nspname NOT IN ('pg_catalog', 'information_schema')
      ORDER BY n.nspname, c.relname, a.attnum;
    ]]

    local relations_sql = [[
      SELECT
        tc.table_schema,
        tc.table_name,
        kcu.column_name,
        ccu.table_schema,
        ccu.table_name,
        ccu.column_name
      FROM information_schema.table_constraints tc
      JOIN information_schema.key_column_usage kcu
        ON tc.constraint_name = kcu.constraint_name
       AND tc.table_schema = kcu.table_schema
      JOIN information_schema.constraint_column_usage ccu
        ON ccu.constraint_name = tc.constraint_name
       AND ccu.table_schema = tc.table_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
      ORDER BY tc.table_schema, tc.table_name, kcu.ordinal_position;
    ]]

    local columns = parse_tsv(column_lines, 5)
    local relations = parse_tsv(relation_lines, 6)
    local entity_lines = {}
    local puml_relation_lines = {}
    local current_entity = nil

    for _, row in ipairs(columns) do
      local schema_name, table_name, column_name, data_type, is_pk = unpack(row)
      local entity_name = schema_name .. "." .. table_name
      local alias = entity_alias(schema_name, table_name)

      if current_entity ~= entity_name then
        if current_entity ~= nil then
          table.insert(entity_lines, "}")
          table.insert(entity_lines, "")
        end

        table.insert(entity_lines, string.format('entity "%s" as %s {', entity_name, alias))
        current_entity = entity_name
      end

      local marker = is_pk == "1" and "*" or " "
      table.insert(entity_lines, string.format("  %s%s: %s", marker, column_name, data_type))
    end

    if current_entity ~= nil then
      table.insert(entity_lines, "}")
      table.insert(entity_lines, "")
    end

    for _, row in ipairs(relations) do
      local schema_name, table_name, column_name, foreign_schema, foreign_table, foreign_column = unpack(row)
      local source_alias = entity_alias(schema_name, table_name)
      local target_alias = entity_alias(foreign_schema, foreign_table)
      local label = string.format("%s -> %s", column_name, foreign_column)
      table.insert(puml_relation_lines, string.format('%s }o--|| %s : "%s"', source_alias, target_alias, label))
    end

    return table.concat(vim.list_extend({
      "@startuml",
      "hide empty members",
      "skinparam classAttributeIconSize 0",
      "left to right direction",
      "",
      "title PostgreSQL Schema",
      "",
    }, vim.list_extend(entity_lines, { "" })), "\n")
      .. table.concat(puml_relation_lines, "\n")
      .. "\n@enduml\n"
  end

  local function open_postgres_schema_diagram(connection, open_preview)
    local columns_sql = [[
      SELECT
        n.nspname,
        c.relname,
        a.attname,
        pg_catalog.format_type(a.atttypid, a.atttypmod),
        EXISTS (
          SELECT 1
          FROM pg_constraint pk
          WHERE pk.conrelid = c.oid
            AND pk.contype = 'p'
            AND a.attnum = ANY (pk.conkey)
        )::int
      FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      JOIN pg_attribute a ON a.attrelid = c.oid
      WHERE c.relkind IN ('r', 'p')
        AND a.attnum > 0
        AND NOT a.attisdropped
        AND n.nspname NOT IN ('pg_catalog', 'information_schema')
      ORDER BY n.nspname, c.relname, a.attnum;
    ]]

    local relations_sql = [[
      SELECT
        tc.table_schema,
        tc.table_name,
        kcu.column_name,
        ccu.table_schema,
        ccu.table_name,
        ccu.column_name
      FROM information_schema.table_constraints tc
      JOIN information_schema.key_column_usage kcu
        ON tc.constraint_name = kcu.constraint_name
       AND tc.table_schema = kcu.table_schema
      JOIN information_schema.constraint_column_usage ccu
        ON ccu.constraint_name = tc.constraint_name
       AND ccu.table_schema = tc.table_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
      ORDER BY tc.table_schema, tc.table_name, kcu.ordinal_position;
    ]]

    local diagram_dir = vim.fn.stdpath("data") .. "/db-diagrams"
    local diagram_path = diagram_dir .. "/" .. schema_diagram_basename(connection) .. ".puml"

    vim.notify("Generating PostgreSQL schema diagram...", vim.log.levels.INFO)

    run_psql(connection, columns_sql, function(column_lines, column_err)
      if column_err then
        vim.notify("DBPostgresSchema: " .. vim.trim(column_err), vim.log.levels.ERROR)
        return
      end

      run_psql(connection, relations_sql, function(relation_lines, relation_err)
        if relation_err then
          vim.notify("DBPostgresSchema: " .. vim.trim(relation_err), vim.log.levels.ERROR)
          return
        end

        local diagram = build_postgres_schema_puml(column_lines or {}, relation_lines or {})

        vim.fn.mkdir(diagram_dir, "p")
        vim.fn.writefile(vim.split(diagram, "\n", { plain = true }), diagram_path)
        vim.cmd.edit(vim.fn.fnameescape(diagram_path))
        vim.bo.filetype = "plantuml"

        if open_preview then
          vim.cmd "PlantumlOpen"
        end

        vim.notify("PostgreSQL schema diagram generated: " .. diagram_path, vim.log.levels.INFO)
      end)
    end)
  end

  vim.api.nvim_create_user_command("DBPostgres", function(opts)
    send("psql " .. postgres_connection_arg(opts.args))
  end, { nargs = "?", desc = "Open psql in a Neovim terminal" })

  vim.api.nvim_create_user_command("DBPostgresSchema", function(opts)
    open_postgres_schema_diagram(postgres_connection_arg(opts.args), false)
  end, { nargs = "?", desc = "Generate a PlantUML schema diagram from PostgreSQL metadata" })

  vim.api.nvim_create_user_command("DBPostgresSchemaPreview", function(opts)
    open_postgres_schema_diagram(postgres_connection_arg(opts.args), true)
  end, { nargs = "?", desc = "Generate a PostgreSQL schema diagram and open PlantUML preview" })

  vim.api.nvim_create_user_command("DBMySQL", function(opts)
    send("mysql " .. (opts.args ~= "" and opts.args or "-h 127.0.0.1 -u root"))
  end, { nargs = "?", desc = "Open mysql/mariadb client in a Neovim terminal" })

  vim.api.nvim_create_user_command("DBRedis", function(opts)
    send("redis-cli " .. opts.args)
  end, { nargs = "*", desc = "Open redis-cli in a Neovim terminal" })

  vim.api.nvim_create_user_command("DBMongo", function(opts)
    send("mongosh " .. (opts.args ~= "" and opts.args or "mongodb://127.0.0.1:27017"))
  end, { nargs = "?", desc = "Open mongosh in a Neovim terminal" })

  vim.api.nvim_create_user_command("DBKafkaTopics", function(opts)
    local bootstrap = opts.args ~= "" and opts.args or "127.0.0.1:9092"
    send("kafka-topics.sh --bootstrap-server " .. bootstrap .. " --list")
  end, { nargs = "?", desc = "List Kafka topics" })

  vim.api.nvim_create_user_command("DBKafkaConsume", function(opts)
    local topic = opts.args ~= "" and opts.args or vim.fn.input "Kafka topic: "
    if topic ~= "" then
      send("kafka-console-consumer.sh --bootstrap-server 127.0.0.1:9092 --topic " .. vim.fn.shellescape(topic) .. " --from-beginning")
    end
  end, { nargs = "?", desc = "Consume Kafka topic" })

  vim.api.nvim_create_user_command("DBKafkaProduce", function(opts)
    local topic = opts.args ~= "" and opts.args or vim.fn.input "Kafka topic: "
    if topic ~= "" then
      send("kafka-console-producer.sh --bootstrap-server 127.0.0.1:9092 --topic " .. vim.fn.shellescape(topic))
    end
  end, { nargs = "?", desc = "Produce Kafka messages" })

  vim.api.nvim_create_user_command("DBKafkaInfo", function(opts)
    send("kcat -b " .. (opts.args ~= "" and opts.args or "127.0.0.1:9092") .. " -L")
  end, { nargs = "?", desc = "Show Kafka broker metadata with kcat" })
end

return M
