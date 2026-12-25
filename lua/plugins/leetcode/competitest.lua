return {
  'xeluxee/competitest.nvim',
  cmd = { 'CompetiTest' },
  keys = {
    -- Under <leader>p, not <leader>c: `ca` and `cr` collided with claudecode.nvim.
    { '<leader>pr', '<cmd>CompetiTest run<cr>', desc = 'CP: Run tests' },
    { '<leader>pa', '<cmd>CompetiTest add_testcase<cr>', desc = 'CP: Add testcase' },
    { '<leader>pe', '<cmd>CompetiTest edit_testcase<cr>', desc = 'CP: Edit testcase' },
    { '<leader>pp', '<cmd>CompetiTest receive problem<cr>', desc = 'CP: Receive problem' },
    { '<leader>pc', '<cmd>CompetiTest receive contest<cr>', desc = 'CP: Receive contest' },
  },
  dependencies = 'MunifTanjim/nui.nvim',
  opts = {
    companion_port = 27121,
    compile_command = {
      cpp = {
        exec = 'g++-15', -- homebrew GCC
        args = {
          '-std=c++17',
          '-Wall',
          '-Wextra',
          '-Wshadow',
          '-fsanitize=address,undefined',
          '-g',
          '-DLOCAL',
          '$(FNAME)',
          '-o',
          '$(FNOEXT)',
        },
      },
      python = {
        exec = 'python3',
        args = { '-m', 'py_compile', '$(FNAME)' },
      },
    },
    run_command = {
      cpp = { exec = './$(FNOEXT)' },
      python = { exec = 'python3', args = { '$(FNAME)' } },
    },
    testcases_use_single_file = false,
    testcases_input_file_format = '$(FNOEXT)_input$(TCNUM).txt',
    testcases_output_file_format = '$(FNOEXT)_output$(TCNUM).txt',
    start_receiving_persistently_on_setup = false, -- manual `:CompetiTest receive problem` (<leader>pp)
    received_files_extension = 'cpp',
    template_file = {
      cpp = vim.fn.stdpath 'config' .. '/templates/cp.cpp',
    },
    evaluate_template_modifiers = false,
  },
}
