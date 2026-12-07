module slave_control_select(
                                input pclk,
                                input preset_n,
                                input mstr_i,
                                input spiswai_i,
                                input [1:0]spi_mode_i,
                                input send_data_i,
                                input [15:0]BaudRateDivisor_i,


                                output reg receive_data_o,
                                output reg ss_o,
                                output tip_o
    );

         reg [15:0] count; //should count how long ths ss is held low.

         localparam spi_run = 2'b00 ,spi_wait =2'b01,spi_stop = 2'b10;

         /*
         slave select goes low when the transmission starts and tip goes high
         indicating the transfer is in progress and would result in error, if the
         cpu tries to access any of the registers.
         once the tranfer is done,
         the receive data should be made high, ss goes high, tip goes low.
         */

         assign tip_o = !ss_o;



         always @(posedge pclk or negedge preset_n) begin

                if(~preset_n) begin

                                receive_data_o <=1'b0;

                                count <= 16'hffff;

                                ss_o <= 1'b1;

                        end

                else begin

                                if(!spiswai_i && (spi_mode_i == spi_run ||spi_mode_i == spi_wait) && mstr_i) begin

                                        if(send_data_i) begin

                                                count <= 16'b0;
                                                ss_o <= 1'b0;
                                                receive_data_o <= 1'b0;

                                                end

                                        else begin //send data mux zero condition

                                                        if(count <= (BaudRateDivisor_i*8) - 1'b1) begin

                                                                if((count == (BaudRateDivisor_i*8)- 1'b1)) begin

                                                                        count <= count + 1'b1;
                                                                        ss_o <= 1'b0;
                                                                        receive_data_o <= 1'b1;

                                                                        end

                                                                else  begin
                                                                        count <= count + 1'b1;
                                                                        ss_o <= 1'b0;
                                                                        receive_data_o <= 1'b0;

                                                                        end
                                                                end //count < if block end

                                                        else begin

                                                                ss_o <= 1'b1;
                                                                receive_data_o <= 1'b0;
                                                                count <= 16'hffff;

                                                                end
                                                        end
                                                end
                                else begin //and gate zero condition

                                                receive_data_o <= 1'b0;
                                                count <= 16'hffff;
                                                ss_o <=1'b1;

                                                end //and gate block end

                                end //else block end


        end     //always block end

endmodule
