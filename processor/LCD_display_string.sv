/*
 * LCD_display_string - returns the character at the specified display index
 *
 *   index  0..15 = line 1
 *   index 16..31 = line 2
 *
 * Each message is a 32-character string (line 1 + line 2).
 * If the message displays a number (show_value = 1), it always appears
 * in the last five positions of line 2 (index 27 to 31), right-aligned.
 * Leading zeros are replaced with spaces; values above 99999 display "*****".
 */
module LCD_display_string (
    index,
    msg,
    arg,
    out
);
 
    input  [4:0]  index;
    input  [31:0] msg;
    input  [31:0] arg;
    output [7:0]  out;
    reg    [7:0]  out;
 
    localparam LCD_START             = 32'd1,
               LCD_MENU              = 32'd2,
               LCD_PROC_RUNNING      = 32'd3,
               LCD_MULTI_TASKING     = 32'd4,
               LCD_SELECT_PROG       = 32'd6,
               LCD_PROC_FINISHED     = 32'd7,
               LCD_LIST_BEGIN        = 32'd8,
               LCD_LIST_PROGRAM      = 32'd9,
               LCD_LIST_END          = 32'd10,
               LCD_PROGS_MENU        = 32'd11,
               LCD_RENAME_NEWNAME    = 32'd12,
               LCD_RENAME_SUCCESS    = 32'd13,
               LCD_DELETE_SUCCESS    = 32'd14,
               LCD_NUM_PROCS         = 32'd15,
               LCD_PROGRAM_PUSH      = 32'd16,
               LCD_MTASK_END         = 32'd17,
               LCD_MTASK_SELECT_PROC = 32'd18,
               LCD_KERNEL_INPUT      = 32'd19,
               LCD_KERNEL_OUTPUT     = 32'd20,
               LCD_BIOS_START        = 32'd21,
               LCD_BIOS_LCD_TEST     = 32'd22,
               LCD_BIOS_ERROR        = 32'd23,
               LCD_BIOS_REG_TEST     = 32'd24,
               LCD_BIOS_ADD_TEST     = 32'd25,
               LCD_BIOS_SUB_TEST     = 32'd26,
               LCD_BIOS_MUL_TEST     = 32'd27,
               LCD_BIOS_DIV_TEST     = 32'd28,
               LCD_BIOS_SLL_TEST     = 32'd29,
               LCD_BIOS_SRL_TEST     = 32'd30,
               LCD_BIOS_MEM_TEST     = 32'd31,
               LCD_BIOS_HD_TEST      = 32'd32,
               LCD_BIOS_IO_TEST      = 32'd33,
               LCD_BIOS_LCD_WARN     = 32'd34,
               LCD_CREATE_ID         = 32'd35,
               LCD_CREATE_SIZE       = 32'd36,
               LCD_CREATE_HIGH       = 32'd37,
               LCD_CREATE_LOW        = 32'd38,
               LCD_CREATE_SUCCESS    = 32'd39,
               LCD_DELETE_CONFIRM    = 32'd40,
               LCD_DELETE_CANCEL     = 32'd41,
               LCD_ERR_INVALID_OPTION= 32'd42,
               LCD_ERR_PROG_NOT_FOUND= 32'd43,
               LCD_ERR_ID_IN_USE     = 32'd44,
               LCD_ERR_INVALID_COUNT = 32'd45,
               LCD_ERR_HD_FULL       = 32'd46,
               LCD_ERR_INVALID_SIZE  = 32'd47,
               LCD_ERR_INVALID_INST  = 32'd48;
 
    wire [3:0] ten_thousands_digit, thousands_digit, hundreds_digit;
    wire [3:0] tens_digit, units_digit;
 
    bin_to_bcd bcd_converter (
        .bin(arg[19:0]),
        .hundred_thousands(),
        .ten_thousands(ten_thousands_digit),
        .thousands(thousands_digit),
        .hundreds(hundreds_digit),
        .tens(tens_digit),
        .units(units_digit)
    );

    wire show_ten_thousands = (ten_thousands_digit != 0);
    wire show_thousands     = show_ten_thousands || (thousands_digit != 0);
    wire show_hundreds      = show_thousands     || (hundreds_digit != 0);
    wire show_tens          = show_hundreds      || (tens_digit != 0);

    wire overflow = (arg > 32'd99999);
 
    reg [255:0] message_text;  // 32 characters, 8 bits each
    reg         show_value;    // 1 = message displays a number
 
    always @* begin
        show_value = 1'b0;
 
        case (msg)
            LCD_START:
                message_text = {"Bem-vindo ao SO!",
                                " Aperte o botao "};
                                
            LCD_MENU:
                message_text = {"1-Exec  2-Multi ",
                                "3-Progs 4-Lista "};
 
            LCD_PROC_RUNNING: begin
                message_text = {"Executando      ",
                                "Processo:  #####"};
                show_value = 1'b1;
            end
 
            LCD_PROC_FINISHED: begin
                message_text = {"Prog. encerrado ",
                                "ID:        #####"};
                show_value = 1'b1;
            end
 
            LCD_MULTI_TASKING: begin
                message_text = {"Multitarefa     ",
                                "Processo:  #####"};
                show_value = 1'b1;
            end
 
            LCD_SELECT_PROG: begin
                message_text = {"Selecione prog. ",
                                "ID:             "};
            end

            LCD_LIST_BEGIN: begin
                message_text = {"Listando progs  ",
                                "Aperte o botao  "};
            end
				
            LCD_LIST_PROGRAM: begin
                message_text = {"Programa no HD  ",
                                "ID:        #####"};
                show_value = 1'b1;
            end

            LCD_LIST_END: begin
                message_text = {"Fim da listagem ",
                                "Total:     #####"};
                show_value = 1'b1;
            end

            LCD_PROGS_MENU: begin
                message_text = {"1-Renom 2-Delet ",
                                "3-Criar         "};
            end

            LCD_RENAME_NEWNAME: begin
                message_text = {"Insira o novo ID",
                                "Novo ID:   #####"};
                show_value = 1'b1;
            end

            LCD_RENAME_SUCCESS: begin
                message_text = {"Prog. renomeado ",
                                "Novo ID:   #####"};
                show_value = 1'b1;
            end
 
            LCD_DELETE_SUCCESS: begin
                message_text = {"Prog. deletado  ",
                                "ID:        #####"};
                show_value = 1'b1;
            end

            LCD_NUM_PROCS: begin
                message_text = {"Num. de process.",
                                "[1, 10]         "};
            end

            LCD_PROGRAM_PUSH: begin
                message_text = {"Prog. adicionado",
                                "ID:         ####"};
                show_value = 1'b1;
            end

            LCD_MTASK_END       : begin
                message_text = {"Todos os progs  ",
                                "foram executados"};
            end

            LCD_MTASK_SELECT_PROC: begin
                message_text = {"Selecione prog. ",
                                "Processo:  #####"};
                show_value = 1'b1;
            end

            LCD_KERNEL_INPUT: begin
                message_text = {"Insira o valor  ",
                                "Proc. ID:       "};
                show_value = 1'b1;
            end
            
            LCD_KERNEL_OUTPUT: begin
                message_text = {"Saida           ",
                                "Proc. ID:       "};
                show_value = 1'b1;
            end

            LCD_BIOS_START: begin
                message_text = {" -----BIOS----- ",
                                "                "};
            end

            LCD_BIOS_LCD_WARN: begin
                message_text = {"Verifique os    ",
                                "segmentos do LCD"};
            end

            LCD_BIOS_LCD_TEST: begin
                message_text = {"0000000000000000",
                                "0000000000000000"};
            end

            LCD_BIOS_ERROR: begin
                message_text = {"Teste Falho     ",
                                "Reinicie o sist."};
            end

            LCD_BIOS_REG_TEST: begin
                message_text = {" -----BIOS----- ",
                                "REGS   [OUT: 10]"};
            end

            LCD_BIOS_ADD_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT: 7+3 = 10] "};
            end

            LCD_BIOS_SUB_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT: 7-3 = 4]  "};
            end

            LCD_BIOS_MUL_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT: 7*3 = 21] "};
            end

            LCD_BIOS_DIV_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT: 21/3 = 7] "};
            end

            LCD_BIOS_SLL_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT: 3<<2 = 12]"};
            end

            LCD_BIOS_SRL_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT: 12>>1 = 6]"};
            end

            LCD_BIOS_MEM_TEST: begin
                message_text = {" -----BIOS----- ",
                                "MEM    [OUT: 55]"};
            end

            LCD_BIOS_HD_TEST: begin
                message_text = {" -----BIOS----- ",
                                "HD     [OUT: 77]"};
            end

            LCD_BIOS_IO_TEST: begin
                message_text = {" -----BIOS----- ",
                                "[OUT = chaves]  "};
            end

            LCD_CREATE_ID: begin
                message_text = {"Novo programa   ",
                                "ID:             "};
            end

            LCD_CREATE_SIZE: begin
                message_text = {"Num. de instr.  ",
                                "[1, 1023]       "};
            end

            LCD_CREATE_HIGH: begin
                message_text = {"Bits 31-16      ",
                                "Instr.:    #####"};
                show_value = 1'b1;
            end

            LCD_CREATE_LOW: begin
                message_text = {"Bits 15-0       ",
                                "Instr.:    #####"};
                show_value = 1'b1;
            end

            LCD_CREATE_SUCCESS: begin
                message_text = {"Prog. criado    ",
                                "ID:        #####"};
                show_value = 1'b1;
            end

            LCD_DELETE_CONFIRM: begin
                message_text = {"Confirmar? 1-Sim",
                                "Deletar ID:#####"};
                show_value = 1'b1;
            end

            LCD_DELETE_CANCEL: begin
                message_text = {"Exclusao cancel.",
                                "ID:        #####"};
                show_value = 1'b1;
            end

            // ---------- mensagens de erro ----------
            LCD_ERR_INVALID_OPTION: begin
                message_text = {"Opcao invalida  ",
                                "Aperte o botao  "};
            end

            LCD_ERR_PROG_NOT_FOUND: begin
                message_text = {"Prog. nao existe",
                                "ID:        #####"};
                show_value = 1'b1;
            end

            LCD_ERR_ID_IN_USE: begin
                message_text = {"ID ja em uso    ",
                                "ID:        #####"};
                show_value = 1'b1;
            end

            LCD_ERR_INVALID_COUNT: begin
                message_text = {"Qtd. invalida   ",
                                "Use de 1 a 10   "};
            end

            LCD_ERR_HD_FULL: begin
                message_text = {"HD cheio        ",
                                "Exclua um prog. "};
            end

            LCD_ERR_INVALID_SIZE: begin
                message_text = {"Tam. invalido   ",
                                "Use de 1 a 1023 "};
            end

            LCD_ERR_INVALID_INST: begin
                message_text = {"Metade negativa ",
                                "Instr.:    #####"};
                show_value = 1'b1;
            end

            default:
                message_text = {"Desconhecido    ",
                                "                "};
        endcase
    end
 
    // ---------- Character at the specified 'index' ----------
    // The first character of the string is stored in the highest bits (255..248),
    // the second in bits 247..240, and so on.
    // "+: 8" selects 8 bits starting at the specified bit position.
    wire [7:0] text_char = message_text[8*(31 - index) +: 8];
 
    // Digit -> ASCII: "0" = 8'h30, so digit n becomes {4'h3, n}
    always @* begin
        if (show_value && index >= 5'd27) begin
            if (overflow)
                out = "*";
            else begin
                case (index)
                    5'd27:   out = show_ten_thousands ? {4'h3, ten_thousands_digit} : " ";
                    5'd28:   out = show_thousands     ? {4'h3, thousands_digit}     : " ";
                    5'd29:   out = show_hundreds      ? {4'h3, hundreds_digit}      : " ";
                    5'd30:   out = show_tens          ? {4'h3, tens_digit}          : " ";
                    default: out = {4'h3, units_digit};
                endcase
            end
        end
        else begin
            out = text_char;
        end
    end
 
endmodule