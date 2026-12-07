module apb_slave_interface (

    input  wire        pclk,      // APB System Clock
    input  wire        preset_n,  // APB Active-Low Reset
    input  wire [2:0]  paddr_i,     // APB Address Bus (Selects which register to read/write)
    input  wire        pwrite_i,    // APB Write/Read Control (1 = Write, 0 = Read)
         input  wire        psel_i,      // APB Slave Select (Wakes up this specific APB slave)
    input  wire        penable_i,   // APB Enable (Indicates the Access phase of the transfer)
    input  wire [7:0]  pwdata_i,    // APB Write Data Bus (Data coming FROM the CPU)
    input  wire        ss_i,        //slave select
         input  wire [7:0]  miso_data_i, // 8-bit payload successfully received
         input  wire        receive_data_i,// 1-tick pulse from Shift Reg saying data is ready
    input  wire        tip_i,      // Transfer Complete Flag (from Shift Reg/Control)

    output reg  [7:0]  prdata_o,    /// APB Read Data Bus (Data going TO the CPU)
    output wire        mstr_o,      ///
         output wire        cpol_o,      /// Clock Polarity (To Baud/Shift Blocks)
         output wire        cpha_o,      /// Clock Phase (To Baud/Shift Blocks)
         output wire        lsbfe_o,     /// LSB-First Enable (To Shift Register)
         output wire        spiswai_o,   /// Stop in Wait mode setting
         output wire  [2:0] sppr_o,      /// Prescaler parameter 1 (To Baud Rate Gen)
    output wire  [2:0] spr_o,       /// Prescaler parameter 2 (To Baud Rate Gen)
         output wire  spi_interrupt_request_o,// Hardware interrupt requesting CPU attention
         output wire        pready_o,    /// APB Ready Signal (Tells CPU the transfer is complete)
    output wire        pslverr_o,   /// APB Slave Error (Indicates an invalid address or fault)
    output reg        send_data_o, /// 1-tick pulse telling Shift Reg to load and send
    output wire  [7:0] mosi_data_o, //0  / 8-bit payload to be transmitted
    output wire  [1:0]  spi_mode_o  // Master/Slave mode setting

   );

        localparam IDLE = 2'b00, SETUP = 2'b01, ENABLE = 2'b10;
        localparam spi_run = 2'b00 ,spi_wait =2'b01,spi_stop = 2'b10;

        wire rd_enb; //read enable
        wire wr_enb; //write enable

        //control signals for status register

        //SPI interrupt flag, this is high when the receive data is high.
//zero when the status register is read, followed by reading of data register.
        reg spif;

        //spi transmit empty flag, high when reset.
        //low when the data register is being written
        //becomes high again, when tip is low/receive data is high.
        reg sptef;

        //mode fault flag
        //it is high, when the ss is low, modfen is high, mstr is high.
        //low when the reset is high.
        reg modf;

        reg [1:0]state,newstate; //variable for the state

        localparam cr2_mask =8'b0001_1011; //8'h1B
        localparam br_mask = 8'b0111_0111; //8'h77

        //default values

        //control register 1 [spie,spe,sptie,mstr,cpo,cpha,ssoe,lsbfe]
        reg [7:0]SPI_CR_1;

        //control register 2 [0,0,0,modfen,bidiroe,0,spiswai,spco]
        reg [7:0]SPI_CR_2;

        //Baudrate register [0,sppr2,sppr1,sppr0,0,spr2,spr1,spr0]
        reg [7:0]SPI_BR;

        //Status register [spif,0,sptef,modf,0,0,0,0]
        wire [7:0]SPI_SR;

        reg [7:0]SPI_DR; //data register




        assign rd_enb = ((state == ENABLE) && (~pwrite_i))?1'b1:1'b0; //read enable mux
        assign wr_enb = ((state == ENABLE) && (pwrite_i))?1'b1:1'b0; //write enable mux

        //one when tries to access the reserved address/ data register.
        assign pslverr_o = ((state == ENABLE) && (~tip_i))?1'b1:1'b0; //slave ready mux

        assign pready_o = (state == ENABLE)?1'b1:1'b0; //pready mux

        //assign send_data_o = (wr_enb &&(paddr_i ==3'b101)) ? 1'b1:1'b0;

        assign cpol_o = SPI_CR_1[3];
        assign cpha_o = SPI_CR_1[2];

        assign mstr_o = SPI_CR_1[4];
        assign lsbfe_o = SPI_CR_1[0];
        assign spiswai_o = SPI_CR_2[1];


        assign sppr_o = SPI_BR[6:4];
        assign spr_o = SPI_BR[2:0];

        assign spi_mode_o = SPI_CR_1[6] ? spi_wait : spi_run;

        //spif and sptef control signals conditions loop

        always @(posedge pclk or negedge preset_n) begin
                if (!preset_n) begin

                                spif  <= 1'b0;
                                sptef <= 1'b1;
                                modf <=1'b0;

                        end

                else begin

                  modf <= !ss_i && SPI_CR_2[4] && mstr_o;

        if (receive_data_i) begin

                                spif <= 1'b1; // Transfer is done, alert the CPU, that the data is ready

                                        end

        else if (rd_enb && (paddr_i == 3'b101)) begin

                                spif <= 1'b0; // CPU read the data, clear the signal

                  end

                  else begin

                                spif <= spif; // If neither happens, holds its previous value

                                end

        if (wr_enb && (paddr_i == 3'b101)) begin

                                sptef <= 1'b0; // CPU wrote a new byte, buffer is full

                  end

                  else if (tip_i) begin

                                sptef <= 1'b1; // Shift register started shifting, buffer is empty again

                  end

                  else begin

                                sptef <= sptef; // If neither happens, holds its previous value

                                end

    end
end

        //high when the spif and sptef are one, and also depends on the spicr1 input.
        //just a indicator flag, if this is low, we need to check the spisr to confirm.
        assign spi_interrupt_request_o = SPI_CR_1[7] && (spif || 1'b0) || SPI_CR_1[5] && sptef;

        assign mosi_data_o = SPI_DR;

        assign SPI_SR = (!preset_n)? 8'h20: {spif,1'b0,sptef,modf,4'b0}; //status register

        //registers always block

        always @(posedge pclk or negedge preset_n) begin

        if(~preset_n) begin

                //default conditions of the registers
                SPI_CR_1 <= 8'h04;
                SPI_CR_2 <= 8'h00;
                SPI_BR <= 8'h00;
                SPI_DR <= 8'h00;
                state <= IDLE;
                send_data_o <= 1'b0;


                end
        else begin

                state <= newstate;


                if(wr_enb) begin //mux before the d flipflop

                        SPI_CR_1 <= (paddr_i == 3'b000)? pwdata_i : SPI_CR_1;
                        SPI_CR_2 <= (paddr_i == 3'b001)? (pwdata_i & cr2_mask) : SPI_CR_2;
                        SPI_BR <= (paddr_i == 3'b010)? (pwdata_i & br_mask) : SPI_BR;

                        SPI_DR <= (paddr_i == 3'b101) ? pwdata_i : SPI_DR;

                        send_data_o <= (paddr_i == 3'b101) ? 1'b1 : 1'b0;

                end

                else begin //mux zero condtion

                        //default conditons
                        /*SPI_CR_1 <= 8'h04;
                        SPI_CR_2 <= 8'h00;
                        SPI_BR <= 8'h00;*/

                        //data register condition
                        send_data_o <= 1'b0;

                        if((SPI_DR == pwdata_i) && (SPI_DR != miso_data_i) && ((spi_mode_o == spi_run) || (spi_mode_o == spi_wait))) begin

                                SPI_DR <= 8'b0;

                        end

                        else begin

                                SPI_DR <= (receive_data_i && ((spi_mode_o == spi_run) || (spi_mode_o == spi_wait))) ? miso_data_i:SPI_DR;


                        end

                end //mux zero end


                end //else end


        end //always end

        //state diagram
        always @(*)begin

        case(state)

                IDLE: begin

                        if(psel_i && ~penable_i) begin

                                newstate = SETUP;

                        end
                        else begin
                                newstate = IDLE;

                        end

                end

                SETUP: begin

                        if(psel_i&& penable_i) begin

                                newstate = ENABLE;

                        end
                        else begin

                                newstate = IDLE;

                        end
                end

                ENABLE: begin

                        if(psel_i && penable_i) begin

                                newstate = ENABLE;
                                end

                        else if(psel_i && ~penable_i) begin

                                        newstate = SETUP;
                                end

                        else begin

                                        newstate = IDLE;

                                end

                        end

                default: begin

                        newstate =IDLE;

                                end

                endcase

        end

        //assigning pr_data_o to the certian registers according to the paddr_in
        always @(*) begin

                if(rd_enb) begin

                        case(paddr_i)

                                3'b000 : prdata_o = SPI_CR_1;
                                3'b001 : prdata_o = SPI_CR_2;
                                3'b010 : prdata_o = SPI_BR;
                                3'b100 : prdata_o = SPI_SR;
                                3'b101 : prdata_o = SPI_DR;

                                default : prdata_o = SPI_CR_1;

                                        endcase
                                end
                                        else begin

                                prdata_o = 8'h00;

                                end

                        end

endmodule
