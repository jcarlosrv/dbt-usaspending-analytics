{% macro fiscal_year(date_column) %}
	case
		when month({{ date_column }}) >= 10 then year({{ date_column}}) + 1
		else year ({{ date_column }})
	end
{% endmacro %}