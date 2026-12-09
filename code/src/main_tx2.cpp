#include <Arduino.h> 
#include <DueTimer.h>
#include <cmath>



volatile int  bit_rate = 25000; 
volatile int bit_index = 0;  // index du bit courant (0 a 9)
volatile int index_byte_anneau = 0;
volatile int index_of_last_refill = -1;
volatile uint8_t anneau_octes_attente[64];
volatile bool is_message_finished = false;
volatile int nombre_octets_en_attente = 0; // entre 0 et 64

//variables d'état d'avancement
volatile bool en_cours_d_envois = false;
volatile int type_of_mess = -1; // 1 -> txt ; 2-> image noir et blanc ; 3-> image couleur
volatile int compte_octet_depuis_transmission = 0;
volatile uint8_t Nlsb = 0; //can also be used as Llsb
volatile uint8_t Nmsb = 0; // can also be used as Lmsb
volatile uint8_t Hmsb1 = 0;
volatile uint8_t Hmsb2 = 0;

volatile bool true_data_strated = false;
volatile uint32_t lenght_data = 0;
volatile uint16_t lenght_lines = 0;
volatile uint16_t lenght_rows = 0;
volatile bool do_we_have_error_regarding_EOT = false;
volatile bool error_regarding_wrong_data_type = false;
volatile bool when_queue_end_message_ends_mode = false;
volatile bool ended_transmission = false;
volatile bool do_we_have_error_regarding_SOT = false;

// fonction tirée de https://www.geeksforgeeks.org/dsa/check-whether-k-th-bit-set-not/
bool checkKthBit(int n, int k) { // Function to check whether the kth bit is set or not 
    // in the integer n.
    k--;
    // Value whose only kth bit 
    // is set. 
    int val = (1<<k);
    
    // If AND operation of n and 
    // value is non-zero, it means
    // k'th bit is set 
    if ((n&val) != 0) {
        return true;
    } 
    
    return false;
}


void a_chaque_bit() {        // TODO : activer la sortie 3.3V
    if (nombre_octets_en_attente != 0){
        if (bit_index == 0){
            REG_PWM_CDTYUPD6 = 420;
            bit_index ++;
        }
        else if (bit_index == 9){
            REG_PWM_CDTYUPD6 = 0;
            bit_index  = 0;
            nombre_octets_en_attente--;
            index_byte_anneau++;
            if (index_byte_anneau >= 64) {
                index_byte_anneau = 0;
            }
        }
        
        else {
            if (checkKthBit(anneau_octes_attente[index_byte_anneau], bit_index)) {
            REG_PWM_CDTYUPD6 = 420;  // 50% duty cycle

            } else {
                REG_PWM_CDTYUPD6 = 0;    // 0% duty cycle
            }
            bit_index++;
        }
    }
    else{
        REG_PWM_CDTYUPD6 = 0;
        if (when_queue_end_message_ends_mode){
            ended_transmission = true;
        }
    }


}


void setup() {
    Serial.begin(115200);
    Serial.println("READY CPL");

    
    // code reciclé de https://forum.arduino.cc/t/due-pwm-frequency/435603
    REG_PMC_PCER1 |= PMC_PCER1_PID36;                     // Enable PWM 
    REG_PIOC_ABSR |= PIO_ABSR_P23;                        // Set PWM pin perhipheral type A or B, in this case B
    REG_PIOC_PDR |= PIO_PDR_P23;                          // Set PWM pin to an output
    REG_PWM_CLK = PWM_CLK_PREA(0) | PWM_CLK_DIVA(1);      // Set the PWM clock rate to 84MHz (84MHz/1) 
    REG_PWM_CMR6 = PWM_CMR_CPRE_CLKA;                     // Enable single slope PWM and set the clock source as CLKA
    REG_PWM_CPRD6 = 840;                                  // Set the PWM frequency 84MHz/100kHz = 840 
    REG_PWM_CDTY6 = 0;                                    // Set the PWM duty cycle 0% au début l'arduino ne doit rien envoyer
    REG_PWM_ENA = PWM_ENA_CHID6;                          // Enable the PWM channel     
    Timer3.attachInterrupt(a_chaque_bit);  // attach the service routine here
    Timer3.setFrequency(bit_rate);          // à chaque bit, on appelle la fonction a_chaque_bit()
    Timer3.start();


}


int index_of_last_refill_handeling63(){
    if (index_of_last_refill == 63){
        return 0;
    }
    else {
        return index_of_last_refill + 1;
    }
}

int index_of_next_i(int i) {
    if (i == 63){
        return 0;
    }
    else {
        return i + 1 ;
    }
}

void reset(){
    bit_index = 0;  // index du bit courant (0 a 7)
    index_byte_anneau = 0;
    index_of_last_refill = -1;
    is_message_finished = false;
    nombre_octets_en_attente = 0;
    Nlsb = 0;
    Nmsb = 0;
    compte_octet_depuis_transmission = 0;
    true_data_strated = false; 
    lenght_data = 0;
    do_we_have_error_regarding_EOT = false;
    error_regarding_wrong_data_type = false;
    when_queue_end_message_ends_mode = false;
    ended_transmission = false;
    do_we_have_error_regarding_SOT = false;
    Hmsb1 = 0;
    Hmsb2 = 0;
    lenght_lines = 0;
    lenght_rows = 0;

}

void loop() {                       // On regarde combien de octes il y a remplir 
                                    //s'il y en a à remplir on les remplis dans l'anneau 
    if (ended_transmission == true){
        en_cours_d_envois = false;
        if (error_regarding_wrong_data_type ){
            Serial.println ("ERR DATATYPE");
        }
        else if (do_we_have_error_regarding_EOT){
            Serial.println ("ERR EOT");
        }
        else if (do_we_have_error_regarding_SOT){
            Serial.println ("ERR SOT");
        }
        else {
            Serial.println("DONE");
        }
        reset();
    }
    if (en_cours_d_envois){
        if (!is_message_finished) {
            if (nombre_octets_en_attente < 64 ){ //si l'anneau est déjà remplis attendre le prochain bit
                    int b = -1;
                    for (int i = index_of_last_refill_handeling63() ;nombre_octets_en_attente != 64 ; i = index_of_next_i(i)){
                        if (Serial.available() > 0) { //code récupére de https://docs.arduino.cc/language-reference/en/functions/communication/serial/read/
                            uint8_t value = Serial.read(); //
                            if (true_data_strated == false){
                                if (compte_octet_depuis_transmission == 0){
                                    if (value != 0xF0){
                                        do_we_have_error_regarding_SOT = true;
                                        ended_transmission = true;
                                        break;
                                    }
                                }
                                if (compte_octet_depuis_transmission == 1){
                                    if (!((type_of_mess == 1 && value == 0x8F)||(type_of_mess == 2 && value == 0xF8)||(type_of_mess == 3 && value == 0x55)))
                                    {
                                        error_regarding_wrong_data_type = true;
                                        ended_transmission = true;
                                        break;
                                    }
                                }
                                else if (compte_octet_depuis_transmission == 2){

                                    Nlsb = value;
                                }
                                else if ( compte_octet_depuis_transmission == 3){
                                    Nmsb = value;
                                    uint16_t haut = (uint16_t)Nmsb << 8;   // 10101010 00000000
                                    if (type_of_mess == 1){
                                        lenght_data = haut | Nlsb;
                                        true_data_strated = true;                                   
                                    }
                                    else {
                                        lenght_lines = haut | Nlsb;
                                    }
                                }
                                else if (compte_octet_depuis_transmission == 4){
                                    if ((type_of_mess == 2 )|| (type_of_mess == 3)){
                                        Hmsb1 = value;
                                    }

                                }
                                else if (compte_octet_depuis_transmission == 5){
                                    if ((type_of_mess == 2 )){
                                        Hmsb2 = value;
                                        uint16_t haut = (uint16_t)Hmsb2 << 8;   // 10101010 00000000
                                        lenght_rows = haut | Hmsb1;
                                        lenght_data = static_cast<uint32_t>(std::ceil((static_cast<double>(lenght_lines * lenght_rows))/8.0));
                                        true_data_strated = true;
                                    }
                                    else if (type_of_mess == 3){
                                        Hmsb2 = value;
                                        uint16_t haut = (uint16_t)Hmsb2 << 8;   // 10101010 00000000
                                        lenght_rows = haut | Hmsb1;
                                        lenght_data = 768 + lenght_rows * lenght_lines;
                                        true_data_strated = true;
                                    }
                                }
                                compte_octet_depuis_transmission++;
                                anneau_octes_attente[i] = value;
                                noInterrupts();
                                nombre_octets_en_attente ++;
                                interrupts();
                                b = i;
                            }
                            else {//true data started
                                if (lenght_data == 0){
                                    if (value == 0x0F){
                                        is_message_finished = true;
                                        true_data_strated = false;
                                    }
                                    else {
                                        do_we_have_error_regarding_EOT = true;
                                        ended_transmission = true;
                                        break;
                                    }
                                    anneau_octes_attente[i] = value;
                                    lenght_data++; // to account for the lenght_data that would otherwhise go to -1
                                }else{
                                    anneau_octes_attente[i] = value;
                                }
                                noInterrupts();
                                nombre_octets_en_attente ++;
                                lenght_data--;
                                if (value == 0x0F && is_message_finished){
                                    when_queue_end_message_ends_mode = true;
                                }
                                interrupts();
                                b= i;
                            }
                        }
                        else {
                            break;
                        }

                    }
                    if (b != -1){
                        index_of_last_refill = b;
                    }
                }
        }
    }
    else{
        if(Serial.available()){
            String message = Serial.readStringUntil('\n');
            if (message.endsWith("\r")){
                message.trim();
            }
            if (message.startsWith("SET_BAUD:")){
                if (message[9] == '2'){
                    bit_rate = 25000;
                    Timer3.setFrequency(bit_rate);          // à chaque bit, on appelle la fonction a_chaque_bit()
                    Timer3.start();
                    Serial.println("OK BAUD 25000");
                }
                else if (message[9] == '5'){
                    bit_rate = 50000;
                    Timer3.setFrequency(bit_rate);          // à chaque bit, on appelle la fonction a_chaque_bit()
                    Timer3.start();
                    Serial.println("OK BAUD 50000");
                }
                else if (message[9] == '1'){
                    bit_rate = 10000;
                    Timer3.setFrequency(bit_rate);          // à chaque bit, on appelle la fonction a_chaque_bit()
                    Timer3.start();
                    Serial.println("OK BAUD 10000");
                }
                else {
                    Serial.println ("ERR");
                }

            }
            else if (message == "SEND_TXT"){
                type_of_mess = 1;
                en_cours_d_envois = true;
                reset();
                Serial.println("READY");
            }
            else if (message == "SEND_IMGBW"){
                type_of_mess = 2;
                en_cours_d_envois = true;
                reset();
                Serial.println("READY");
            }
            else if (message == "SEND_IMG256"){
                type_of_mess =3;
                en_cours_d_envois = true;
                reset();
                Serial.println("READY");
            }
            else {
                Serial.println("ERR " + message );
            }

        }
    }
    
}