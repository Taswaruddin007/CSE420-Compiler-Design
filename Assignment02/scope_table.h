#include "symbol_info.h"

class scope_table
{
private:
    int bucket_count;
    int unique_id;
    scope_table *parent_scope = NULL;
    vector<list<symbol_info *>> table;

    int hash_function(string name)
    {
        // write your hash function here
        int hash_value = 0;
        for (char ch : name)
        {
            hash_value += (int)ch;
        }
        int idx = hash_value % bucket_count;
        return idx;
    }

public:
    scope_table();
    scope_table(int bucket_count, int unique_id, scope_table *parent_scope);
    scope_table *get_parent_scope();
    int get_unique_id();
    symbol_info *lookup_in_scope(symbol_info* symbol);
    bool insert_in_scope(symbol_info* symbol);
    bool delete_from_scope(symbol_info* symbol);
    void print_scope_table(ofstream& outlog);
    ~scope_table();

    // you can add more methods if you need
};

// complete the methods of scope_table class

scope_table::scope_table()
{
    this->bucket_count = 10;
    this->unique_id = 0;
    this->parent_scope = NULL;
    table.resize(bucket_count);
}

scope_table::scope_table(int bucket_count, int unique_id, scope_table *parent_scope)
{
    this->bucket_count = bucket_count;
    this->unique_id = unique_id;
    this->parent_scope = parent_scope;
    table.resize(bucket_count);
}

scope_table *scope_table::get_parent_scope()
{
    return parent_scope;
}

int scope_table::get_unique_id()
{
    return unique_id;
}

bool scope_table::insert_in_scope(symbol_info *symbol)
{
    int idx = hash_function(symbol->get_name());
    for(symbol_info *s : table[idx])
    {
        if(s->get_name() == symbol->get_name())
        {
            return false;
        }
    }
    table[idx].push_back(symbol);
    return true;
}

bool scope_table::delete_from_scope(symbol_info* symbol)
{
    int idx = hash_function(symbol -> get_name());
    list<symbol_info *> &bucket = table[idx];
    for(auto it = bucket.begin(); it != bucket.end(); ++it)
    {
        if((*it)->get_name() == symbol -> get_name())
        {
            delete *it;
            bucket.erase(it);
            return true;
        }
    }
    return false;
}

symbol_info *scope_table::lookup_in_scope(symbol_info* symbol)
{
    int idx = hash_function(symbol -> get_name());
    for(symbol_info *s : table[idx])
    {
        if(s -> get_name() == symbol -> get_name())
        {
            return s;
        }
    }
    return NULL;
}

void scope_table::print_scope_table(ofstream& outlog)
{
    outlog << "ScopeTable # " + to_string(unique_id) << endl;
    for(int i = 0; i < bucket_count; i++)
    {
        if(!table[i].empty())
        {
            outlog << i << " --> " << endl;
            for(symbol_info *s : table[i])
            {
                outlog << "< " << s->get_name() << " : " << s->get_type() << " >" << endl;

                if (!s->get_symbol_type().empty())
                {
                    outlog << s->get_symbol_type() << endl;
                }

                if (s->get_symbol_type() == "Function Definition")
                {
                    outlog << "Return Type: " << s->get_return_type() << endl;
                    vector<pair<string, string>> params = s->get_parameters();
                    outlog << "Number of Parameters: " << params.size() << endl;
                    outlog << "Parameter Details: ";
                    for (size_t p = 0; p < params.size(); p++)
                    {
                        if (p > 0)
                        {
                            outlog << ", ";
                        }
                        outlog << params[p].second << " " << params[p].first;
                    }
                    outlog << endl;
                }
                else if (!s->get_return_type().empty())
                {
                    outlog << "Type: " << s->get_return_type() << endl;
                }

                if (s->get_symbol_type() == "Array")
                {
                    outlog << "Size: " << s->get_array_size() << endl;
                }

                outlog << endl;
            }
        }
    }
    outlog << endl;
}

scope_table::~scope_table()
{
    for(int i = 0; i < bucket_count; i++)
    {
        for(symbol_info *s : table[i])
        {
            delete s;
        }
        table[i].clear();
    }
    table.clear();
}
