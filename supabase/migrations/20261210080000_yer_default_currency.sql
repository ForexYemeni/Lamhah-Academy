-- Make Yemeni Rial (YER) the platform default currency for the local market
UPDATE supported_currencies SET is_default = false;
UPDATE supported_currencies SET is_default = true, sort_order = 1 WHERE code = 'YER';
UPDATE supported_currencies SET sort_order = 2 WHERE code = 'USD';
UPDATE supported_currencies SET sort_order = 3 WHERE code = 'SAR';
