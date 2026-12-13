<?php

namespace App\Modules\Payments\Services;

class KhqrPayloadBuilder
{
    /**
     * Generates an EMVCo / Bakong KHQR TLV string with ABA Bank dual-currency P2P tags
     * and CRC-16/CCITT-FALSE checksum.
     */
    public function build(
        string $merchantAccountId,
        string $merchantName,
        string $currency,
        float $amount,
        string $billNumber,
        string $city = 'Phnom Penh',
    ): array {
        $currencyCode = $currency === 'KHR' ? '116' : '840';
        $formattedAmount = $currency === 'KHR'
            ? (string) ((int) round($amount))
            : number_format($amount, 2, '.', '');

        $abaUsd = (string) config('cineflow.payment.aba_account_usd', '012319648');
        $abaKhr = (string) config('cineflow.payment.aba_account_khr', '012319646');
        $bankName = (string) config('cineflow.payment.aba_bank_name', 'ABA Bank');
        $p2pId = (string) config('cineflow.payment.aba_p2p_id', '3431AECC5DA8');

        $tag29 = $this->tlv(
            '29',
            $this->tlv('00', $merchantAccountId)
            .$this->tlv('01', $abaUsd)
            .$this->tlv('02', $bankName)
        );

        $tag40 = $this->tlv(
            '40',
            $this->tlv('00', 'abaP2P')
            .$this->tlv('01', $p2pId)
            .$this->tlv('02', $abaUsd)
            .$this->tlv('03', $abaKhr)
            .$this->tlv('04', 'Dual')
        );

        $additionalData = $billNumber !== ''
            ? $this->tlv('62', $this->tlv('01', $billNumber))
            : '';

        $nowMs = (int) floor(microtime(true) * 1000);
        $expMs = $nowMs + (15 * 60 * 1000);
        $timestampTag = $this->tlv(
            '99',
            $this->tlv('00', (string) $nowMs).$this->tlv('01', (string) $expMs)
        );

        $safeName = mb_substr($merchantName, 0, 25);
        $safeCity = mb_substr($city, 0, 15);

        $payloadWithoutCrc = ''
            .$this->tlv('00', '01')
            .$this->tlv('01', '12')
            .$tag29
            .$tag40
            .$this->tlv('52', '5999')
            .$this->tlv('53', $currencyCode)
            .$this->tlv('54', $formattedAmount)
            .$this->tlv('58', 'KH')
            .$this->tlv('59', $safeName)
            .$this->tlv('60', $safeCity)
            .$additionalData
            .$timestampTag
            .'6304';

        $crc = $this->crc16($payloadWithoutCrc);
        $fullQr = $payloadWithoutCrc.$crc;

        return [
            'payload' => $fullQr,
            'md5' => md5($fullQr),
        ];
    }

    private function tlv(string $tag, string $value): string
    {
        $length = str_pad((string) strlen($value), 2, '0', STR_PAD_LEFT);

        return $tag.$length.$value;
    }

    private function crc16(string $data): string
    {
        $crc = 0xFFFF;
        $length = strlen($data);

        for ($i = 0; $i < $length; $i++) {
            $crc ^= ord($data[$i]) << 8;
            for ($j = 0; $j < 8; $j++) {
                $crc = ($crc & 0x8000) !== 0
                    ? (($crc << 1) ^ 0x1021) & 0xFFFF
                    : ($crc << 1) & 0xFFFF;
            }
        }

        return strtoupper(str_pad(dechex($crc), 4, '0', STR_PAD_LEFT));
    }
}
